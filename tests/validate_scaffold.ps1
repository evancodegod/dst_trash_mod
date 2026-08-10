$modRoot = Split-Path -Parent $PSScriptRoot
$requiredFiles = @('modinfo.lua', 'README.md')
foreach ($relativePath in $requiredFiles) {
    $path = Join-Path $modRoot $relativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing required file: $relativePath"
    }
}

$modInfo = Get-Content -Raw (Join-Path $modRoot 'modinfo.lua')
foreach ($requiredLine in @(
    'api_version = 10',
    'dst_compatible = true',
    'client_only_mod = false',
    'all_clients_require_mod = true',
    'modid = "trash_slot"'
)) {
    if ($modInfo -notmatch [regex]::Escape($requiredLine)) {
        throw "modinfo.lua is missing: $requiredLine"
    }
}

$readme = Get-Content -Raw (Join-Path $modRoot 'README.md')
foreach ($requiredText in @('Trash Slot', 'bottom-left', 'server')) {
    if ($readme -notmatch [regex]::Escape($requiredText)) {
        throw "README.md is missing: $requiredText"
    }
}

Write-Output 'Trash Slot scaffold validation passed.'
