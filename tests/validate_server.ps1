$modRoot = Split-Path -Parent $PSScriptRoot
$serverPath = Join-Path $modRoot 'scripts/trash_slot_server.lua'
$componentPath = Join-Path $modRoot 'scripts/components/trash_slot.lua'
$replicaPath = Join-Path $modRoot 'scripts/components/trash_slot_replica.lua'
foreach ($path in @($serverPath, $componentPath, $replicaPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing server state file: $path"
    }
}

$server = Get-Content -Raw $serverPath
$component = Get-Content -Raw $componentPath
$replica = Get-Content -Raw $replicaPath

foreach ($requiredText in @('TryPlace', 'TryTake', 'Clear', 'IsHolding', 'RemoveItem', 'CanAcceptCount', 'GiveActiveItem')) {
    if (($server + $component) -notmatch [regex]::Escape($requiredText)) {
        throw "Server state is missing: $requiredText"
    }
}
if ($component -notmatch 'SetItem') {
    throw 'Trash component must publish a replicated item reference.'
}
if ($replica -notmatch 'net_entity|GetItem|SetItem') {
    throw 'Trash replica must expose the replicated item reference.'
}
if ($server -match 'DropItem|DropActiveItem') {
    throw 'Trash transactions must never drop items.'
}
if ($server -notmatch 'item:Remove\(\)') {
    throw 'Server deletion must call item:Remove().' 
}

Write-Output 'Server validation passed.'
