local TrashSlot = Class(function(self, inst)
    self.inst = inst
    self.item = nil
end)

function TrashSlot:GetItem()
    return self.item
end

function TrashSlot:SetItem(item)
    self.item = item
    if self.inst.replica ~= nil and self.inst.replica.trash_slot ~= nil then
        self.inst.replica.trash_slot:SetItem(item)
    end
end

function TrashSlot:Clear()
    local item = self.item
    self:SetItem(nil)
    if item ~= nil and item:IsValid() then
        item:Remove()
    end
end

function TrashSlot:OnRemoveFromEntity()
    self:Clear()
end

return TrashSlot
