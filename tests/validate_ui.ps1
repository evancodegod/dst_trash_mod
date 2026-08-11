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
    'inventory_corner.tex',
    'inventory_filler.tex',
    'NATIVE_SLOT_SIZE',
    'NATIVE_SLOT_SCALE',
    'TRASH_FRAME_BORDER',
    'local TRASH_FRAME_BORDER = 12',
    'TRASH_FRAME_SIZE',
    'local TRASH_FRAME_SIZE = NATIVE_SLOT_SIZE + TRASH_FRAME_BORDER * 2',
    'local function CreateFramePiece',
    'framePiece:SetClickable(false)',
    'framePiece:ScaleToSize(TRASH_FRAME_BORDER, TRASH_FRAME_SIZE)',
    'framePiece:SetRotation(rotation or 0)',
    'local frameScaleX, frameScaleY, frameScaleZ = framePiece:GetLooseScale()',
    'framePiece:SetScale(-frameScaleX, frameScaleY, frameScaleZ)',
    'local frame = root:AddChild(Widget("TrashSlotFrame"))',
    'local left = CreateFramePiece(frame, "inventory_corner.tex", 0, false)',
    'local right = CreateFramePiece(frame, "inventory_corner.tex", 0, true)',
    'local top = CreateFramePiece(frame, "inventory_filler.tex", 90, false)',
    'local bottom = CreateFramePiece(frame, "inventory_filler.tex", 90, true)',
    'left:SetPosition(-frame_half + border_half, 0, 0)',
    'right:SetPosition(frame_half - border_half, 0, 0)',
    'top:SetPosition(0, frame_half - border_half, 0)',
    'bottom:SetPosition(0, -frame_half + border_half, 0)',
    'TRASH_SLOT_HIGHLIGHT_SCALE',
    'TRASH_HUD_INSET',
    'controls.trashSlotFrame',
    'controls.trashSlot.base_scale = NATIVE_SLOT_SCALE',
    'controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE',
    'frame:SetClickable(false)',
    'frame:SetScale(NATIVE_SLOT_SCALE)',
    'frame:SetPosition(TRASH_FRAME_SIZE * 0.5, TRASH_FRAME_SIZE * 0.5, 0)',
    'controls.trashSlot:SetPosition(TRASH_FRAME_SIZE * 0.5, TRASH_FRAME_SIZE * 0.5, 0)',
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
if ($ui -match 'widgets/threeslice|ThreeSlice\(') {
    throw 'UI integration must use a compact four-piece frame instead of ThreeSlice.'
}
if ($ui -match 'TRASH_FRAME_SIDE_PADDING|TRASH_FRAME_FILLER_ALLOWANCE|TRASH_FRAME_WIDTH|TRASH_FRAME_HEIGHT') {
    throw 'UI integration must not retain the old side-rail frame dimensions.'
}
if ($ui -match 'framePiece:SetScale\(-1, 1, 1\)') {
    throw 'Mirrored frame pieces must preserve their non-uniform ScaleToSize dimensions.'
}
if ($ui -match 'local frameScale = framePiece:GetLooseScale\(\)|frameScale\.x|frameScale\.y|frameScale\.z') {
    throw 'GetLooseScale must be handled as numeric X/Y/Z return values.'
}
if ($ui -match 'widgets/inventorybar|inventory\.maxslots|AddEquipSlot') {
    throw 'UI integration must not modify the vanilla inventory layout.'
}
if ($ui -notmatch 'bottom-left|bottomleft|ANCHOR_LEFT') {
    throw 'UI integration must anchor the slot to the bottom-left.'
}

Write-Output 'UI validation passed.'
