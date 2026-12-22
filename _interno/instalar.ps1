<#
  INSTALAR O CELULAR VIRTUAL DO ANDROID  -  de dois cliques no INSTALAR.cmd
  O que ele faz, na ordem:
    1. confere o computador (64 bits, espaco em disco, internet)
    2. arruma um Java (usa o que ja tem, senao baixa 44 MB do oficial)
    3. baixa as ferramentas do Google (148 MB)
    4. baixa o Android e o emulador (uns 3 GB, essa parte demora)
    5. monta o celular virtual
    6. cria o atalho na Area de Trabalho
    7. abre o celular
#>
$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'

# ---- onde tudo vai ficar ----
$Raiz    = Join-Path $env:USERPROFILE 'CelularVirtual'
$Sdk     = Join-Path $Raiz  'AndroidSdk'
$AvdHome = Join-Path $Raiz  'AndroidAvd'
$JavaDir = Join-Path $Raiz  'Java'
$Nome    = 'CelularVirtual'
$Imagem  = 'system-images;android-36;google_apis_playstore;x86_64'
$UrlFerr = 'https://dl.google.com/android/repository/commandlinetools-win-13114758_latest.zip'
$UrlJava = 'https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jre/hotspot/normal/eclipse'
# A versao 19 usa o sdkmanager Java. A versao 23 redireciona para o Android CLI.
$Bin     = Join-Path $Sdk 'cmdline-tools\19.0\bin'

function Titulo($t) { Write-Host ""; Write-Host "  $t" -ForegroundColor Cyan }
function Bom($t)    { Write-Host "    ok  $t" -ForegroundColor Green }
function Nota($t)   { Write-Host "    $t" -ForegroundColor Yellow }
function Falha($t)  { Write-Host ""; Write-Host "  ERRO: $t" -ForegroundColor Red; exit 1 }

function Baixar($url, $destino, $oQue, $sha1 = '') {
    if (Test-Path -LiteralPath $destino) {
        if (-not $sha1 -or (Get-FileHash -LiteralPath $destino -Algorithm SHA1).Hash -eq $sha1) { Bom "$oQue (ja baixado)"; return }
        Move-Item -LiteralPath $destino -Destination ($destino + '.incompleto-' + [guid]::NewGuid().ToString('N'))
    }
    Nota "baixando $oQue ..."
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $parcial = $destino + '.partial'
    try {
        Invoke-WebRequest -Uri $url -OutFile $parcial -UseBasicParsing -TimeoutSec 1800
        if ($sha1 -and (Get-FileHash -LiteralPath $parcial -Algorithm SHA1).Hash -ne $sha1) { throw 'Checksum invalido' }
        Move-Item -LiteralPath $parcial -Destination $destino
    } catch {
        Falha "nao consegui baixar $oQue. $($_.Exception.Message)"
    }
    $sw.Stop()
    $mb = [math]::Round((Get-Item $destino).Length / 1MB, 1)
    Bom ("$oQue baixado ({0} MB em {1:N0}s)" -f $mb, $sw.Elapsed.TotalSeconds)
}

function Descompactar($zip, $destino) {
    if (Test-Path -LiteralPath $destino) { throw "A pasta temporaria ja existe: $destino" }
    New-Item -ItemType Directory -Path $destino | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($zip, $destino)
}

function JavaServe($exe) {
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $false }
    $p = New-Object System.Diagnostics.Process
    $p.StartInfo.FileName = $exe
    $p.StartInfo.Arguments = '-version'
    $p.StartInfo.UseShellExecute = $false
    $p.StartInfo.CreateNoWindow = $true
    $p.StartInfo.RedirectStandardError = $true
    $p.StartInfo.RedirectStandardOutput = $true
    try {
        [void]$p.Start()
        $txt = $p.StandardError.ReadToEnd() + $p.StandardOutput.ReadToEnd()
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { return $false }
    } catch { return $false } finally { $p.Dispose() }
    $m = [regex]::Match($txt, '"(\d+)')
    if (-not $m.Success) { return $false }
    return ([int]$m.Groups[1].Value -ge 17)
}

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor White
Write-Host "   CELULAR VIRTUAL DO ANDROID  -  instalacao automatica" -ForegroundColor White
Write-Host "  ============================================================" -ForegroundColor White

# ---- 1. o computador da conta? ----
Titulo "1 de 7  -  conferindo o computador"
if (-not [Environment]::Is64BitOperatingSystem) { Falha "este Windows nao e 64 bits." }
$arquitetura = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
if ($arquitetura -ne 'AMD64') { Falha "este instalador requer Windows x64 (AMD64)." }
Bom "Windows x64"

$disco = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($Raiz))
$livreGB = $disco.AvailableFreeSpace / 1GB
if ($livreGB -lt 12) {
    Falha ("precisa de 12 GB livres no disco de destino. Agora tem {0:N1} GB." -f $livreGB)
}
Bom ("espaco livre no destino: {0:N1} GB" -f $livreGB)

try {
    $null = Invoke-WebRequest -Uri 'https://dl.google.com' -Method Head -UseBasicParsing -TimeoutSec 20
    Bom "internet funcionando"
} catch {
    Falha "sem internet. Confira a conexao e tente de novo."
}

# virtualizacao: e o que faz o emulador voar em vez de arrastar.
# ATENCAO na ordem: quando o Hyper-V esta ligado, o Windows reporta
# VirtualizationFirmwareEnabled como False mesmo com tudo certo.
# Por isso o HypervisorPresent vem PRIMEIRO. Inverter isso da alarme falso.
$cs  = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
if ($cs.HypervisorPresent) {
    Bom "virtualizacao ligada (o celular vai rodar rapido)"
} elseif ($cpu.VirtualizationFirmwareEnabled) {
    Nota "o seu processador tem virtualizacao, mas o Windows ainda nao ligou ela"
    Nota "se o celular ficar lento: Menu Iniciar, escreva 'recursos do Windows',"
    Nota "ligue 'Plataforma de Hipervisor do Windows' e reinicie."
} else {
    Nota "ATENCAO: a virtualizacao parece desligada neste computador"
    Nota "o celular abre, mas pode ficar MUITO lento ou nem subir"
    Nota "como ligar: reinicie, entre na BIOS/UEFI e ative 'Intel VT-x' ou 'SVM Mode'"
}

New-Item -ItemType Directory -Force -Path $Raiz, $Sdk, $AvdHome | Out-Null

# ---- 2. Java ----
Titulo "2 de 7  -  arrumando o Java (o motor que roda o instalador do Google)"
$javaHome = $null
$candidatos = @()
if ($env:JAVA_HOME) { $candidatos += (Join-Path $env:JAVA_HOME 'bin\java.exe') }
$noPath = Get-Command java -ErrorAction SilentlyContinue
if ($noPath) { $candidatos += $noPath.Source }
foreach ($p in @(
    "$env:ProgramFiles\Android\Android Studio\jbr\bin\java.exe",
    "$env:LOCALAPPDATA\Programs\Android Studio\jbr\bin\java.exe",
    (Join-Path $JavaDir 'bin\java.exe')
)) { $candidatos += $p }

foreach ($c in $candidatos) {
    if (JavaServe $c) {
        $javaHome = Split-Path (Split-Path $c -Parent) -Parent
        Bom "aproveitei o Java que ja existe: $c"
        break
    }
}

if (-not $javaHome) {
    Nota "este computador nao tem Java. Vou baixar o oficial (44 MB)."
    $zipJava = Join-Path $env:TEMP 'java-celular.zip'
    Baixar $UrlJava $zipJava "o Java"
    $tempJava = Join-Path $Raiz ('_java_temp-' + [guid]::NewGuid().ToString('N'))
    Descompactar $zipJava $tempJava
    $achado = Get-ChildItem -LiteralPath $tempJava -Filter 'java.exe' -Recurse |
              Where-Object { $_.DirectoryName -like '*\bin' } | Select-Object -First 1
    if (-not $achado) { Falha "o Java baixado veio estranho. Tente de novo." }
    $origJava = Split-Path $achado.DirectoryName -Parent
    if (Test-Path $JavaDir) { Falha "a pasta $JavaDir ja existe. Verifique o Java nela antes de continuar." }
    Move-Item -LiteralPath $origJava -Destination $JavaDir
    Remove-Item -LiteralPath $tempJava -Recurse -Force
    $javaHome = $JavaDir
    Bom "Java instalado em $javaHome"
}
$env:JAVA_HOME = $javaHome
$env:PATH = (Join-Path $javaHome 'bin') + ';' + $env:PATH

# Executa arquivos .bat com o quoting exigido pelo cmd.exe, inclusive com espacos.
function RodaGoogle($executavel, [string[]]$argumentos, $log, $respostas = '', $silencioso = $false) {
    $partes = @('"' + $executavel + '"')
    foreach ($arg in $argumentos) { $partes += '"' + $arg + '"' }
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $env:ComSpec
    $info.Arguments = '/d /s /c "' + ($partes -join ' ') + '"'
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $processo = New-Object System.Diagnostics.Process
    $processo.StartInfo = $info
    [void]$processo.Start()
    $saida = $processo.StandardOutput.ReadLineAsync()
    $erros = $processo.StandardError.ReadLineAsync()
    if ($respostas) {
        try { $processo.StandardInput.Write($respostas) } catch [System.IO.IOException] { }
    }
    $processo.StandardInput.Close()
    $gravador = [System.IO.StreamWriter]::new($log, $false, [System.Text.Encoding]::UTF8)
    $gravador.AutoFlush = $true
    try {
        while ($null -ne $saida -or $null -ne $erros) {
            $recebeu = $false
            if ($null -ne $saida -and $saida.IsCompleted) {
                $linha = $saida.Result
                if ($null -eq $linha) { $saida = $null }
                else { $gravador.WriteLine($linha); if (-not $silencioso) { Write-Host $linha }; $saida = $processo.StandardOutput.ReadLineAsync() }
                $recebeu = $true
            }
            if ($null -ne $erros -and $erros.IsCompleted) {
                $linha = $erros.Result
                if ($null -eq $linha) { $erros = $null }
                else { $gravador.WriteLine($linha); if (-not $silencioso) { Write-Host $linha }; $erros = $processo.StandardError.ReadLineAsync() }
                $recebeu = $true
            }
            if (-not $recebeu) { Start-Sleep -Milliseconds 50 }
        }
        $processo.WaitForExit()
        return $processo.ExitCode
    } finally {
        $gravador.Dispose()
        $processo.Dispose()
    }
}

# ---- 3. as ferramentas do Google ----
Titulo "3 de 7  -  baixando as ferramentas do Google (148 MB)"
$zipFerr = Join-Path $env:TEMP 'android-ferramentas-19.0.zip'
if (-not (Test-Path (Join-Path $Bin 'sdkmanager.bat'))) {
    Baixar $UrlFerr $zipFerr "as ferramentas" '54a582f3bf73e04253602f2d1c80bd5868aac115'
    Nota "descompactando ..."
    $tmp = Join-Path $env:TEMP ('android-ferramentas-19.0-' + [guid]::NewGuid().ToString('N'))
    Descompactar $zipFerr $tmp
    $orig = Join-Path $tmp 'cmdline-tools'
    if (-not (Test-Path $orig)) { Falha "o zip do Google veio em formato inesperado." }
    $dest = Join-Path $Sdk 'cmdline-tools\19.0'
    New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
    if (Test-Path -LiteralPath $dest) { Move-Item -LiteralPath $dest -Destination ($dest + '.incompleto-' + [guid]::NewGuid().ToString('N')) }
    Move-Item $orig $dest
    Remove-Item $tmp -Recurse -Force
    Bom "ferramentas prontas"
} else {
    Bom "ferramentas ja estavam instaladas"
}
$sdkmanager = Join-Path $Bin 'sdkmanager.bat'
$avdmanager = Join-Path $Bin 'avdmanager.bat'
if (-not (Test-Path $sdkmanager)) { Falha "nao achei o instalador do Google em $Bin" }

# ---- 4. aceitar as licencas ----
Titulo "4 de 7  -  aceitando as licencas do Google"
$logLic = Join-Path $env:TEMP 'celular-licencas.log'
$rc = RodaGoogle $sdkmanager @(('--sdk_root=' + $Sdk), '--licenses') $logLic (("y`r`n") * 80) $true
$txtLic = if (Test-Path $logLic) { Get-Content $logLic -Raw } else { '' }
if ($rc -ne 0 -or $txtLic -match 'not all.*licenses.*accepted|licenses.*not accepted\.') {
    Falha "nao consegui aceitar as licencas. Veja o log em $logLic"
} else {
    Bom "licencas do Google aceitas"
}

# ---- 5. o Android e o emulador (a parte demorada) ----
Titulo "5 de 7  -  baixando o Android e o emulador"
Nota "sao uns 3 GB. Vai demorar. Pode deixar rodando, nao feche a janela."
$antes = Get-Date
$logPacotes = Join-Path $env:TEMP 'celular-pacotes.log'
try {
    & (Join-Path $PSScriptRoot 'pacotes.ps1') -Sdk $Sdk -Raiz $Raiz
} catch {
    $_ | Out-String | Set-Content -LiteralPath $logPacotes -Encoding UTF8
    Falha "nao consegui instalar os pacotes. Veja o log em $logPacotes"
}
$min = [math]::Round(((Get-Date) - $antes).TotalMinutes, 1)
if (-not (Test-Path (Join-Path $Sdk 'emulator\emulator.exe')) -or -not (Test-Path (Join-Path $Sdk 'platform-tools\adb.exe')) -or -not (Test-Path (Join-Path $Sdk 'system-images\android-36\google_apis_playstore\x86_64\source.properties'))) {
    Falha "a instalacao dos pacotes nao terminou. Veja o log em $logPacotes"
}
Bom "Android e emulador instalados em $min minutos"

# agora da pra perguntar pro proprio emulador se a aceleracao funciona
$emuExe = Join-Path $Sdk 'emulator\emulator.exe'
$accel = (& { $ErrorActionPreference = 'Continue'; & $emuExe -accel-check 2>&1 | Out-String })
if ($accel -match 'is installed and usable|accelerator is operational') {
    Bom "aceleracao do emulador: funcionando"
}
if ($accel -match 'not installed|nao instalado|failed|disabled') {
    Nota "a aceleracao do emulador NAO esta ativa:"
    foreach ($linha in ($accel -split "`n")) { if ($linha.Trim()) { Nota $linha.Trim() } }
    Nota "o celular vai abrir, mas devagar. Ligue a virtualizacao e melhora."
}

# ---- 6. montar o celular ----
Titulo "6 de 7  -  montando o celular virtual"
$env:ANDROID_AVD_HOME = $AvdHome
$env:ANDROID_HOME     = $Sdk
$env:ANDROID_SDK_ROOT = $Sdk

$jaTem = Test-Path (Join-Path $AvdHome "$Nome.avd\config.ini")
if ($jaTem) {
    Bom "o celular $Nome ja existia, vou so ajustar"
} else {
    $logAvd = Join-Path $env:TEMP 'celular-avd.log'
    $rcAvd = RodaGoogle $avdmanager @('create', 'avd', '-n', $Nome, '-k', $Imagem, '--device', 'pixel_8') $logAvd "no`r`n"
    if ($rcAvd -ne 0) { Falha "nao consegui criar o celular. Veja o log em $logAvd" }
    Bom "celular montado"
}

# ajustes na ficha do celular
$cfg = Join-Path $AvdHome "$Nome.avd\config.ini"
if (-not (Test-Path $cfg)) { Falha "nao achei a ficha do celular em $cfg" }

$ramGB   = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
$ramCel  = [int][math]::Min(6144, [math]::Max(2048, ($ramGB * 1024 / 2)))
Bom ("memoria do computador: {0} GB  ->  memoria do celular: {1} MB" -f $ramGB, $ramCel)

function Ajusta($arquivo, $chave, $valor) {
    $linhas = Get-Content $arquivo
    $achou = $false
    $novas = foreach ($l in $linhas) {
        if ($l -match ("^" + [regex]::Escape($chave) + "=")) { $achou = $true; "$chave=$valor" }
        else { $l }
    }
    if (-not $achou) { $novas += "$chave=$valor" }
    [IO.File]::WriteAllLines($arquivo, [string[]]$novas, (New-Object Text.UTF8Encoding($false)))
}

Ajusta $cfg 'hw.keyboard'      'yes'
Ajusta $cfg 'hw.keyboard.lid'  'yes'
Ajusta $cfg 'hw.gpu.enabled'   'yes'
# swiftshader = video por software: funciona em qualquer PC, sem depender de placa
Ajusta $cfg 'hw.gpu.mode'      'swiftshader_indirect'
Ajusta $cfg 'hw.ramSize'       "$ramCel"
Bom "teclado ligado, memoria ajustada, video acelerado"

# ---- 7. atalho ----
Titulo "7 de 7  -  criando o atalho na Area de Trabalho"

# leva o abridor pra dentro da pasta instalada: o atalho nao depende do zip
$pastaPacote = Split-Path $PSScriptRoot -Parent
$destinoInterno = Join-Path $Raiz '_interno'
New-Item -ItemType Directory -Force -Path $destinoInterno | Out-Null
$origemAbrir = Join-Path $PSScriptRoot 'abrir.ps1'
$destinoAbrir = Join-Path $destinoInterno 'abrir.ps1'
if ([IO.Path]::GetFullPath($origemAbrir) -ne [IO.Path]::GetFullPath($destinoAbrir)) {
    Copy-Item -LiteralPath $origemAbrir -Destination $destinoAbrir -Force
}
$abridor = Join-Path $Raiz 'ABRIR CELULAR.cmd'
$origemCmd = Join-Path $pastaPacote 'ABRIR CELULAR.cmd'
if ([IO.Path]::GetFullPath($origemCmd) -ne [IO.Path]::GetFullPath($abridor)) {
    Copy-Item -LiteralPath $origemCmd -Destination $abridor -Force
}

$atalho = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Abrir celular Android.lnk'
$ws  = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut($atalho)
$lnk.TargetPath       = $abridor
$lnk.WorkingDirectory = $Raiz
$lnk.Description      = 'Abre o celular virtual do Android'
$ico = Join-Path $Sdk 'emulator\emulator.exe'
if (Test-Path $ico) { $lnk.IconLocation = "$ico,0" }
$lnk.Save()
Bom "atalho criado: $atalho"

# ---- fim ----
Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host "   TUDO PRONTO" -ForegroundColor Green
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "   O celular vai abrir agora." -ForegroundColor White
Write-Host ""
Write-Host "   Da proxima vez, e so dois cliques no atalho" -ForegroundColor White
Write-Host "   'Abrir celular Android', na sua Area de Trabalho." -ForegroundColor White
Write-Host ""
Write-Host "   Na primeira vez, entre na sua conta Google dentro do" -ForegroundColor White
Write-Host "   celular, igual voce faz num celular novo." -ForegroundColor White
Write-Host ""
Write-Host "   Pasta instalada: $Raiz" -ForegroundColor DarkGray
Write-Host ""

Start-Process -FilePath $abridor
exit 0
