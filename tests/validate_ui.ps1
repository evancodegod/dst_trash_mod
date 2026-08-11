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
    'widgets/image',
    'TrashSlotFrame',
    'inventory_bg.tex',
    'NATIVE_SLOT_SIZE',
    'NATIVE_SLOT_SCALE',
    'TRASH_FRAME_WIDTH',
    'local TRASH_FRAME_WIDTH = 128',
    'TRASH_FRAME_HEIGHT',
    'local TRASH_FRAME_HEIGHT = 108',
    'local frame = root:AddChild(Widget("TrashSlotFrame"))',
    'local frameBackground = frame:AddChild(Image("images/hud.xml", "inventory_bg.tex"))',
    'frameBackground:ScaleToSize(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT)',
    'frameBackground:SetClickable(false)',
    'frameBackground:SetPosition(0, 0, 0)',
    'TRASH_SLOT_HIGHLIGHT_SCALE',
    'TRASH_HUD_INSET',
    'controls.trashSlotFrame',
    'controls.trashSlot.base_scale = NATIVE_SLOT_SCALE',
    'controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE',
    'frame:SetClickable(false)',
    'frame:SetScale(NATIVE_SLOT_SCALE)',
    'frame:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)',
    'controls.trashSlot:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)',
    'root:SetPosition(TRASH_HUD_INSET, TRASH_HUD_INSET, 0)',
    'controls.mousefollow:MoveToFront()',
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
if ($ui -match 'widgets/threeslice|ThreeSlice\(') {
    throw 'UI integration must use a compact four-piece frame instead of ThreeSlice.'
}
if ($ui -match 'inventory_corner\.tex|inventory_filler\.tex|CreateFramePiece|framePiece:|TRASH_FRAME_BORDER|TRASH_FRAME_SIZE|GetLooseScale|SetRotation') {
    throw 'UI integration must use one native inventory-bar shell instead of rotated frame strips.'
}
$mousefollowMoveToFront = $ui.IndexOf('controls.mousefollow:MoveToFront()')
$hoverMoveToFront = $ui.IndexOf('controls.hover:MoveToFront()')
if ($mousefollowMoveToFront -lt 0 -or $hoverMoveToFront -lt $mousefollowMoveToFront) {
    throw 'The picked-up item layer must move in front of the trash UI before text hover content.'
}
if ($ui -match 'widgets/inventorybar|inventory\.maxslots|AddEquipSlot') {
    throw 'UI integration must not modify the vanilla inventory layout.'
}
if ($ui -notmatch 'bottom-left|bottomleft|ANCHOR_LEFT') {
    throw 'UI integration must anchor the slot to the bottom-left.'
}

Write-Output 'UI validation passed.'
