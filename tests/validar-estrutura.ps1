$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$obrigatorios = @(
    'INSTALAR.cmd', 'ABRIR CELULAR.cmd', 'LEIA-ME.txt', 'README.md',
    '_interno\instalar.ps1', '_interno\abrir.ps1', '_interno\pacotes.ps1',
    'docs\PUBLICAR-NO-GITHUB.md', '.gitignore', '.gitattributes'
)
foreach ($nome in $obrigatorios) {
    if (-not (Test-Path -LiteralPath (Join-Path $raiz $nome) -PathType Leaf)) {
        throw "Ficheiro em falta: $nome"
    }
}
foreach ($nome in $obrigatorios | Where-Object { $_ -like '*.ps1' }) {
    $tokens = $null
    $erros = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $raiz $nome), [ref]$tokens, [ref]$erros)
    if ($erros.Count) { throw ("Erro de sintaxe em {0}: {1}" -f $nome, ($erros | Out-String)) }
}
Write-Host 'Estrutura e sintaxe PowerShell validadas.'
