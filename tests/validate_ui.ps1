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
foreach ($requiredText in @(
    'Install',
    'widgets/controls',
    'ShowCraftingAndInventory',
    'HideCraftingAndInventory',
    'ANCHOR_LEFT',
    'ANCHOR_BOTTOM',
    'refreshhudsize',
    'trash_slot_item_dirty',
    'widgets/threeslice',
    'inventory_corner.tex',
    'inventory_filler.tex',
    'NATIVE_SLOT_SIZE',
    'NATIVE_SLOT_SCALE',
    'TRASH_FRAME_SIDE_PADDING',
    'TRASH_FRAME_WIDTH',
    'TRASH_FRAME_FILLER_ALLOWANCE',
    'local TRASH_FRAME_FILLER_ALLOWANCE = 4',
    'local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2 + TRASH_FRAME_FILLER_ALLOWANCE',
    'TRASH_FRAME_HEIGHT',
    'TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE',
    'TRASH_SLOT_HIGHLIGHT_SCALE',
    'TRASH_HUD_INSET',
    'Flow(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT, true)',
    'controls.trashSlotFrame',
    'controls.trashSlot.base_scale = NATIVE_SLOT_SCALE',
    'controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE',
    'frame:SetClickable(false)',
    'SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)',
    'root:SetPosition(TRASH_HUD_INSET, TRASH_HUD_INSET, 0)',
    'controls.hover:MoveToFront()',
    'trashSlotFrame:Show()',
    'trashSlotFrame:Hide()'
)) {
    if (($ui + $main) -notmatch [regex]::Escape($requiredText)) {
        throw "UI integration is missing: $requiredText"
    }
}
if ($ui -match 'SetPosition\(56, 58, 0\)') {
    throw 'UI integration must not use the old hard-coded corner position.'
}
if ($ui -match 'SetPosition\(slot_edge \* 0\.5, slot_edge \* 0\.5, 0\)') {
    throw 'UI integration must center the slot inside the wooden frame.'
}
if ($ui -match 'TRASH_FRAME_HEIGHT\s*=\s*150') {
    throw 'UI integration must use the native one-slot frame height.'
}
if ($ui -match 'local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE \+ TRASH_FRAME_SIDE_PADDING \* 2(?:\r?\n|$)') {
    throw 'UI integration must leave room for a ThreeSlice filler segment.'
}
if ($ui -match 'widgets/inventorybar|inventory\.maxslots|AddEquipSlot') {
    throw 'UI integration must not modify the vanilla inventory layout.'
}
if ($ui -notmatch 'bottom-left|bottomleft|ANCHOR_LEFT') {
    throw 'UI integration must anchor the slot to the bottom-left.'
}

Write-Output 'UI validation passed.'
