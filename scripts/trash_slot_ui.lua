local Widget = require "widgets/widget"
local Image = require "widgets/image"
local TrashSlotWidget = require "widgets/trashslot"

local TrashSlotUI = {}
local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6
local TRASH_FRAME_BORDER = 12
local TRASH_FRAME_SIZE = NATIVE_SLOT_SIZE + TRASH_FRAME_BORDER * 2
local TRASH_SLOT_HIGHLIGHT_SCALE = 1.3
local TRASH_HUD_INSET = 16

local function GetReplicaItem(controls)
    local owner = controls.owner
    local replica = owner ~= nil
        and owner.replica ~= nil
        and owner.replica.trash_slot
        or nil
    return replica ~= nil and replica:GetItem() or nil
end

local function RefreshItem(controls)
    if controls.trashSlotVisible and controls.trashSlot ~= nil then
        controls.trashSlot:SetItem(GetReplicaItem(controls))
    end
end

local function ShowTrashSlot(controls)
    if controls.trashSlotVisible or controls.trashSlot == nil then
        return
    end

    controls.trashSlotVisible = true
    controls.trashSlotFrame:Show()
    controls.trashSlot:Show()
    controls.trashSlotRoot:MoveToFront()
    if controls.hover ~= nil then
        controls.hover:MoveToFront()
    end
    RefreshItem(controls)
end

local function HideTrashSlot(controls, client)
    if not controls.trashSlotVisible then
        return
    end

    client.Clear()
    controls.trashSlotVisible = false
    controls.trashSlot:ClearItem()
    controls.trashSlotFrame:Hide()
    controls.trashSlot:Hide()
end

local function CreateFramePiece(parent, texture, rotation, mirror)
    local framePiece = parent:AddChild(Image("images/hud.xml", texture))
    framePiece:SetClickable(false)
    framePiece:SetRotation(rotation or 0)
    framePiece:ScaleToSize(TRASH_FRAME_BORDER, TRASH_FRAME_SIZE)
    if mirror then
        local frameScaleX, frameScaleY, frameScaleZ = framePiece:GetLooseScale()
        framePiece:SetScale(-frameScaleX, frameScaleY, frameScaleZ)
    end
    return framePiece
end

local function InstallOnControls(controls, client)
    if controls.trashSlotInstalled then
        return
    end
    controls.trashSlotInstalled = true

    local root = controls:AddChild(Widget("TrashSlotRoot"))
    root:SetHAnchor(ANCHOR_LEFT)
    root:SetVAnchor(ANCHOR_BOTTOM)
    root:SetScaleMode(SCALEMODE_PROPORTIONAL)
    root:SetMaxPropUpscale(MAX_HUD_SCALE)
    root:SetScale(TheFrontEnd:GetHUDScale())

    controls.trashSlotRoot = root
    local frame = root:AddChild(Widget("TrashSlotFrame"))
    local frame_half = TRASH_FRAME_SIZE * 0.5
    local border_half = TRASH_FRAME_BORDER * 0.5
    local left = CreateFramePiece(frame, "inventory_corner.tex", 0, false)
    left:SetPosition(-frame_half + border_half, 0, 0)
    local right = CreateFramePiece(frame, "inventory_corner.tex", 0, true)
    right:SetPosition(frame_half - border_half, 0, 0)
    local top = CreateFramePiece(frame, "inventory_filler.tex", 90, false)
    top:SetPosition(0, frame_half - border_half, 0)
    local bottom = CreateFramePiece(frame, "inventory_filler.tex", 90, true)
    bottom:SetPosition(0, -frame_half + border_half, 0)
    frame:SetScale(NATIVE_SLOT_SCALE)
    frame:SetPosition(TRASH_FRAME_SIZE * 0.5, TRASH_FRAME_SIZE * 0.5, 0)
    frame:SetClickable(false)
    frame:MoveToBack()
    controls.trashSlotFrame = frame

    controls.trashSlot = root:AddChild(
        TrashSlotWidget(controls.owner, client.Place, client.Take)
    )
    controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)
    controls.trashSlot.base_scale = NATIVE_SLOT_SCALE
    controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE
    controls.trashSlot:SetPosition(TRASH_FRAME_SIZE * 0.5, TRASH_FRAME_SIZE * 0.5, 0)
    root:SetPosition(TRASH_HUD_INSET, TRASH_HUD_INSET, 0)
    controls.trashSlotVisible = false
    controls.trashSlotFrame:Hide()
    controls.trashSlot:Hide()

    local oldShow = controls.ShowCraftingAndInventory
    local oldHide = controls.HideCraftingAndInventory

    controls.ShowCraftingAndInventory = function(self, ...)
        local result = oldShow(self, ...)
        ShowTrashSlot(self)
        return result
    end

    controls.HideCraftingAndInventory = function(self, ...)
        HideTrashSlot(self, client)
        local result = oldHide(self, ...)
        return result
    end

    controls.owner.HUD.inst:ListenForEvent("refreshhudsize", function()
        if controls.trashSlotRoot ~= nil then
            controls.trashSlotRoot:SetScale(TheFrontEnd:GetHUDScale())
        end
    end)

    controls.owner:ListenForEvent("trash_slot_item_dirty", function()
        RefreshItem(controls)
    end)

    if controls.craftingandinventoryshown then
        ShowTrashSlot(controls)
    end
end

function TrashSlotUI.Install(client, addClassPostConstruct)
    addClassPostConstruct("widgets/controls", function(controls)
        InstallOnControls(controls, client)
    end)
end

return TrashSlotUI
