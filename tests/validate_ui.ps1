$modRoot = Split-Path -Parent $PSScriptRoot
$uiPath = Join-Path $modRoot 'scripts/trash_slot_ui.lua'
$mainPath = Join-Path $modRoot 'modmain.lua'
foreach ($path in @($uiPath, $mainPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing UI integration file: $path"
    }
}

$ui = Get-Content -Raw $uiPath
$main = Get-Content -Raw $mainPath
foreach ($requiredText in @('Install', 'widgets/controls', 'ShowCraftingAndInventory', 'HideCraftingAndInventory', 'ANCHOR_LEFT', 'ANCHOR_BOTTOM', 'refreshhudsize', 'trash_slot_item_dirty', 'NATIVE_SLOT_SIZE', 'NATIVE_SLOT_SCALE', 'slot_edge', 'SetScale(NATIVE_SLOT_SCALE)', 'SetPosition(slot_edge * 0.5, slot_edge * 0.5, 0)')) {
    if (($ui + $main) -notmatch [regex]::Escape($requiredText)) {
        throw "UI integration is missing: $requiredText"
    }
}
if ($ui -match 'SetPosition\(56, 58, 0\)') {
    throw 'UI integration must position the slot from the scaled native slot edge.'
}
if ($ui -match 'widgets/inventorybar|inventory\.maxslots|AddEquipSlot') {
    throw 'UI integration must not modify the vanilla inventory layout.'
}
if ($ui -notmatch 'bottom-left|bottomleft|ANCHOR_LEFT') {
    throw 'UI integration must anchor the slot to the bottom-left.'
}

Write-Output 'UI validation passed.'
