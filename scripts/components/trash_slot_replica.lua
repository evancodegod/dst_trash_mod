local TrashSlotReplica = Class(function(self, inst)
    self.inst = inst
    self.item = net_entity(inst.GUID, "trash_slot.item", "trash_slot_item_dirty")
end)

function TrashSlotReplica:GetItem()
    local item = self.item:value()
    return item ~= nil and item:IsValid() and item or nil
end

function TrashSlotReplica:SetItem(item)
    self.item:set(item)
end

return TrashSlotReplica
