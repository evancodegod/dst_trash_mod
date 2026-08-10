local ItemSlot = require "widgets/itemslot"
local ItemTile = require "widgets/itemtile"

local TrashSlot = Class(ItemSlot, function(self, owner, onPlace, onTake)
    ItemSlot._ctor(self, "images/hud.xml", "inv_slot.tex", owner)
    self.owner = owner
    self.onPlace = onPlace
    self.onTake = onTake
    self.item = nil

    self:SetClickable(true)
    self:SetHoverText("Trash Slot\nReplacing or closing the inventory destroys the item.")
end)

function TrashSlot:SetItem(item)
    if item == nil or not item:IsValid() then
        self:ClearItem()
        return
    end

    self.item = item
    self:SetTile(ItemTile(item))
end

function TrashSlot:ClearItem()
    self.item = nil
    self:SetTile(nil)
end

function TrashSlot:OnControl(control, down)
    if TrashSlot._base.OnControl(self, control, down) then
        return true
    end

    if not down then
        return false
    end

    if control == CONTROL_ACCEPT
        or control == CONTROL_SECONDARY
        or control == CONTROL_SPLITSTACK then
        local inventory = self.owner ~= nil
            and self.owner.replica ~= nil
            and self.owner.replica.inventory
            or nil
        local active_item = inventory ~= nil and inventory:GetActiveItem() or nil

        if active_item ~= nil and self.onPlace ~= nil then
            self.onPlace(active_item)
        elseif self.item ~= nil and self.item:IsValid() and self.onTake ~= nil then
            self.onTake()
        end

        return true
    end

    return false
end

return TrashSlot
