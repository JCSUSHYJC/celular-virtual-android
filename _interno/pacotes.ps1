param([Parameter(Mandatory=$true)][string]$Sdk, [Parameter(Mandatory=$true)][string]$Raiz)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Instalar-PacoteAndroid($manifesto, $pacote, $destino, $arquivoEsperado) {
    if (Test-Path -LiteralPath (Join-Path $destino $arquivoEsperado)) {
        Write-Host "    ok  $pacote ja instalado"
        return
    }
    $resposta = Invoke-WebRequest -Uri $manifesto -UseBasicParsing -TimeoutSec 120
    $xml = [xml]$resposta.Content
    $candidatos = @()
    foreach ($p in $xml.SelectNodes('//*[local-name()="remotePackage"]')) {
        if ($p.GetAttribute('path') -ne $pacote) { continue }
        foreach ($a in $p.SelectNodes('.//*[local-name()="archive"]')) {
            $hostOs = $a.SelectSingleNode('./*[local-name()="host-os"]')
            if ($hostOs -and $hostOs.InnerText -ne 'windows') { continue }
            $complete = $a.SelectSingleNode('./*[local-name()="complete"]')
            if (-not $complete) { continue }
            $url = $complete.SelectSingleNode('./*[local-name()="url"]').InnerText
            $hash = $complete.SelectSingleNode('./*[local-name()="checksum"]').InnerText
            if ($url -and $hash -match '^[a-fA-F0-9]{40}$') {
                $size = [long]$complete.SelectSingleNode('./*[local-name()="size"]').InnerText
                $candidatos += [pscustomobject]@{ Url=$url; Hash=$hash; Size=$size }
            }
        }
    }
    if (-not $candidatos.Count) { throw "Pacote $pacote nao encontrado no manifesto." }
    $selecionado = $candidatos[0]
    $cache = Join-Path $Sdk '.sdk\arch'
    foreach ($c in $candidatos) {
        $cached = Join-Path $cache $c.Hash
        if ((Test-Path -LiteralPath $cached -PathType Leaf) -and (Get-FileHash -LiteralPath $cached -Algorithm SHA1).Hash -eq $c.Hash) { $selecionado = $c; break }
    }
    $zip = Join-Path $cache $selecionado.Hash
    $downloadProprio = $false
    if (-not (Test-Path -LiteralPath $zip -PathType Leaf) -or (Get-FileHash -LiteralPath $zip -Algorithm SHA1).Hash -ne $selecionado.Hash) {
        $downloads = Join-Path $Raiz 'Downloads'
        New-Item -ItemType Directory -Force -Path $downloads | Out-Null
        $zip = Join-Path $downloads $selecionado.Url
        if (-not (Test-Path -LiteralPath $zip)) {
            $base = [uri]::new([uri]$manifesto, '.')
            $urlCompleta = [uri]::new($base, $selecionado.Url).AbsoluteUri
            Write-Host "    baixando $pacote de $urlCompleta ..."
            $parcial = $zip + '.partial'
            $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
            if ($curl) {
                $logCurl = $zip + '.download.log'
                $terminou = $false
                for ($tentativa = 1; $tentativa -le 8; $tentativa++) {
                    Write-Host "    tentativa $tentativa de 8, continuando $parcial"
                    $linha = '--fail --location --silent --show-error --continue-at - --speed-time 45 --speed-limit 1024 --connect-timeout 30 --max-time 600 --output "' + $parcial + '" "' + $urlCompleta + '"'
                    $proc = Start-Process -FilePath $curl.Source -ArgumentList $linha -PassThru -WindowStyle Hidden -RedirectStandardError $logCurl
                    while (-not $proc.HasExited) {
                        $bytes = if (Test-Path -LiteralPath $parcial) { (Get-Item -LiteralPath $parcial).Length } else { 0 }
                        $percentagem = if ($selecionado.Size -gt 0) { [int][math]::Min(100, (100.0 * $bytes / $selecionado.Size)) } else { 0 }
                        Write-Progress -Activity "Download de $pacote" -Status "$percentagem% ($([math]::Round($bytes / 1MB, 1)) MB)" -PercentComplete $percentagem
                        Start-Sleep -Seconds 3
                        $proc.Refresh()
                    }
                    $proc.WaitForExit()
                    Write-Progress -Activity "Download de $pacote" -Completed
                    if ($proc.ExitCode -eq 0) { $terminou = $true; break }
                    if ($proc.ExitCode -eq 33) { throw "O servidor nao aceitou retomar o download. Consulte $logCurl" }
                    Start-Sleep -Seconds 3
                }
                if (-not $terminou) { throw "Download interrompido. O arquivo parcial foi preservado. Consulte $logCurl" }
            } else {
                Invoke-WebRequest -Uri $urlCompleta -OutFile $parcial -UseBasicParsing -TimeoutSec 3600
            }
            Move-Item -LiteralPath ($zip + '.partial') -Destination $zip
        }
        $downloadProprio = $true
    }
    if ((Get-FileHash -LiteralPath $zip -Algorithm SHA1).Hash -ne $selecionado.Hash) {
        if ($downloadProprio) { Move-Item -LiteralPath $zip -Destination ($zip + '.incompleto-' + [guid]::NewGuid().ToString('N')) }
        throw "Checksum invalido para $zip. Execute novamente para tentar outro download."
    }
    Write-Host "    extraindo $pacote ..."
    $temp = Join-Path $Sdk ('.celular-extract-' + [guid]::NewGuid().ToString('N'))
    $sdkFull = [IO.Path]::GetFullPath($Sdk).TrimEnd('\') + '\'
    if (-not [IO.Path]::GetFullPath($temp).StartsWith($sdkFull, [StringComparison]::OrdinalIgnoreCase)) { throw 'Diretorio temporario invalido.' }
    New-Item -ItemType Directory -Path $temp | Out-Null
    try {
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $temp)
        $origens = @(Get-ChildItem -LiteralPath $temp -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName $arquivoEsperado) })
        if ($origens.Count -ne 1) { throw "Estrutura inesperada no pacote $pacote." }
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destino) | Out-Null
        if (Test-Path -LiteralPath $destino) {
            $backup = $destino + '.incompleto-' + [guid]::NewGuid().ToString('N')
            Move-Item -LiteralPath $destino -Destination $backup
        }
        Move-Item -LiteralPath $origens[0].FullName -Destination $destino
    } finally {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
    if ($downloadProprio) { Remove-Item -LiteralPath $zip -Force }
    Write-Host "    ok  $pacote instalado"
}

$repo = 'https://dl.google.com/android/repository/repository2-1.xml'
$imagens = 'https://dl.google.com/android/repository/sys-img/google_apis_playstore/sys-img2-1.xml'
Instalar-PacoteAndroid $repo 'platform-tools' (Join-Path $Sdk 'platform-tools') 'adb.exe'
Instalar-PacoteAndroid $repo 'emulator' (Join-Path $Sdk 'emulator') 'emulator.exe'
Instalar-PacoteAndroid $imagens 'system-images;android-36;google_apis_playstore;x86_64' (Join-Path $Sdk 'system-images\android-36\google_apis_playstore\x86_64') 'system.img'

# O zip do emulador pode conter source.properties sem package.xml.
# O avdmanager precisa do registro local para reconhecer o pacote.
$emuDir = Join-Path $Sdk 'emulator'
$packageXml = Join-Path $emuDir 'package.xml'
if (-not (Test-Path -LiteralPath $packageXml)) {
    $props = ConvertFrom-StringData (Get-Content -LiteralPath (Join-Path $emuDir 'source.properties') -Raw)
    $versao = $props['Pkg.Revision'].Split('.')
    $major = [int]$versao[0]
    $minor = if ($versao.Length -gt 1) { [int]$versao[1] } else { 0 }
    $micro = if ($versao.Length -gt 2) { [int]$versao[2] } else { 0 }
    $xml = @"
<?xml version="1.0" encoding="UTF-8"?>
<r:repository xmlns:r="http://schemas.android.com/repository/android/common/02" xmlns:g="http://schemas.android.com/repository/android/generic/02" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><localPackage path="emulator" obsolete="false"><type-details xsi:type="g:genericDetailsType"/><revision><major>$major</major><minor>$minor</minor><micro>$micro</micro></revision><display-name>Android Emulator</display-name></localPackage></r:repository>
"@
    [IO.File]::WriteAllText($packageXml, $xml, (New-Object Text.UTF8Encoding($false)))
    Write-Host '    ok  metadados locais do emulador registrados'
}
