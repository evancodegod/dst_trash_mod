local Widget = require "widgets/widget"
local TrashSlotWidget = require "widgets/trashslot"

local TrashSlotUI = {}
local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6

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
    controls.trashSlot:Show()
    controls.trashSlotRoot:MoveToFront()
    RefreshItem(controls)
end

local function HideTrashSlot(controls, client)
    if not controls.trashSlotVisible then
        return
    end

    client.Clear()
    controls.trashSlotVisible = false
    controls.trashSlot:ClearItem()
    controls.trashSlot:Hide()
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
    controls.trashSlot = root:AddChild(
        TrashSlotWidget(controls.owner, client.Place, client.Take)
    )
    local slot_edge = NATIVE_SLOT_SIZE * NATIVE_SLOT_SCALE
    controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)
    controls.trashSlot:SetPosition(slot_edge * 0.5, slot_edge * 0.5, 0)
    controls.trashSlotVisible = false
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
