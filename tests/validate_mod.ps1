$modRoot = Split-Path -Parent $PSScriptRoot
$validators = @(
    'validate_scaffold.ps1',
    'validate_server.ps1',
    'validate_rpc.ps1',
    'validate_widget.ps1',
    'validate_ui.ps1'
)

$shell = Get-Command pwsh -ErrorAction SilentlyContinue
if ($shell -eq $null) {
    $shell = Get-Command powershell -ErrorAction SilentlyContinue
}
if ($shell -eq $null) {
    throw 'Could not find pwsh or Windows PowerShell.'
}

foreach ($validator in $validators) {
    & $shell.Source -NoProfile -File (Join-Path $PSScriptRoot $validator)
    if ($LASTEXITCODE -ne 0) {
        throw "Validator failed: $validator"
    }
}

$modInfo = Get-Content -Raw (Join-Path $modRoot 'modinfo.lua')
if ($modInfo -match 'client_only_mod\s*=\s*true') {
    throw 'Trash Slot must not be client-only.'
}
if ($modInfo -notmatch 'all_clients_require_mod\s*=\s*true') {
    throw 'Trash Slot must be required by all clients.'
}

$readme = Get-Content -Raw (Join-Path $modRoot 'README.md')
foreach ($requiredText in @('Static validation currently passes', 'Live DST smoke tests remain unobserved')) {
    if ($readme -notmatch [regex]::Escape($requiredText)) {
        throw "README.md is missing final status text: $requiredText"
    }
}

Write-Output 'Full Trash Slot validation passed.'
