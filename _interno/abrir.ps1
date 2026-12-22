$ErrorActionPreference = 'Stop'
$raiz = Join-Path $env:USERPROFILE 'CelularVirtual'
$sdk = Join-Path $raiz 'AndroidSdk'
$env:ANDROID_AVD_HOME = Join-Path $raiz 'AndroidAvd'
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$nome = 'CelularVirtual'
$emu = Join-Path $sdk 'emulator\emulator.exe'
$adb = Join-Path $sdk 'platform-tools\adb.exe'

try {
    if (-not (Test-Path -LiteralPath $emu -PathType Leaf)) {
        throw 'Emulador nao encontrado. Execute INSTALAR.cmd primeiro.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $env:ANDROID_AVD_HOME "$nome.avd\config.ini"))) {
        throw 'Celular virtual nao encontrado. Execute INSTALAR.cmd primeiro.'
    }
    # Evita abrir outra instancia do mesmo AVD quando ja esta ligado.
    if (Test-Path -LiteralPath $adb -PathType Leaf) {
        $preferencia = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $dispositivos = & $adb devices 2>$null
            foreach ($linha in $dispositivos) {
                if ($linha -match '^(emulator-\d+)\s+device\s*$') {
                    $serial = $Matches[1]
                    $avd = & $adb -s $serial emu avd name 2>$null
                    if ($avd -contains $nome) {
                        Write-Host 'O celular virtual ja esta ligado.'
                        exit 0
                    }
                }
            }
        } finally { $ErrorActionPreference = $preferencia }
    }
    $logs = Join-Path $raiz 'logs'
    New-Item -ItemType Directory -Force -Path $logs | Out-Null
    $id = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $saida = Join-Path $logs "emulador-$id.log"
    $erros = Join-Path $logs "emulador-$id-erros.log"
    Write-Host 'A abrir o celular virtual. A primeira inicializacao pode demorar.'
    $processo = Start-Process -FilePath $emu -ArgumentList @('-avd', $nome, '-gpu', 'swiftshader_indirect') -RedirectStandardOutput $saida -RedirectStandardError $erros -PassThru
    Start-Sleep -Seconds 2
    $processo.Refresh()
    if ($processo.HasExited -and $processo.ExitCode -ne 0) { throw "O emulador terminou com erro. Consulte $saida e $erros" }
    Write-Host "Registos: $logs"
    exit 0
} catch {
    Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
