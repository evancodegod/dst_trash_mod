$modRoot = Split-Path -Parent $PSScriptRoot
$mainPath = Join-Path $modRoot 'modmain.lua'
$clientPath = Join-Path $modRoot 'scripts/trash_slot_client.lua'
foreach ($path in @($mainPath, $clientPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing RPC file: $path"
    }
}

$main = Get-Content -Raw $mainPath
$client = Get-Content -Raw $clientPath
foreach ($requiredText in @('AddReplicableComponent', 'AddPlayerPostInit', 'AddModRPCHandler', 'PLACE', 'TAKE', 'CLEAR', 'TryPlace', 'TryTake')) {
    if ($main -notmatch [regex]::Escape($requiredText)) {
        throw "modmain.lua is missing: $requiredText"
    }
}
if ($client -notmatch 'SendModRPCToServer' -or $client -notmatch 'GetModRPC') {
    throw 'Client helper must send the trash slot RPCs.'
}
if ($main -match 'require\s*\(\s*["'']scripts/') {
    throw 'Local mod modules must be loaded with GLOBAL.require from the mod scripts environment.'
}
if ($main -notmatch 'local\s+require\s*=\s*GLOBAL\.require') {
    throw 'modmain.lua must define local require = GLOBAL.require.'
}

Write-Output 'RPC validation passed.'
