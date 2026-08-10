local TrashSlotServer = {}

local function GetSlot(player)
    if player == nil or not player:IsValid()
        or player.components == nil
        or player.components.inventory == nil
        or player.components.trash_slot == nil then
        return nil
    end

    return player.components.trash_slot
end

local function IsOwnedInventoryItem(player, item)
    local slot = GetSlot(player)
    return slot ~= nil
        and item ~= nil
        and item:IsValid()
        and item.components ~= nil
        and item.components.inventoryitem ~= nil
        and player.components.inventory:IsHolding(item, true)
end

local function ParkItem(player, item)
    local inventory = player.components.inventory
    if not IsOwnedInventoryItem(player, item) then
        return false
    end

    local removed = inventory:RemoveItem(item, true, true)
    if removed ~= item or not item:IsValid() then
        return false
    end

    item.components.inventoryitem:OnPutInInventory(player)
    return true
end

local function GetStackSize(item)
    local stackable = item ~= nil and item.components ~= nil and item.components.stackable or nil
    return stackable ~= nil and stackable:StackSize() or 1
end

local function ReturnToInventory(player, item)
    local inventory = player.components.inventory
    local inventoryItem = item.components.inventoryitem
    local canUseActiveCursor = not inventoryItem.islockedinslot
        and inventoryItem.cangoincontainer ~= false

    if canUseActiveCursor then
        inventory:GiveActiveItem(item)
        if inventory:GetActiveItem() == item then
            return true
        end
    else
        local wasIgnoreFull = inventory.ignorefull
        inventory.ignorefull = true
        local result = inventory:GiveItem(item)
        inventory.ignorefull = wasIgnoreFull
        if result then
            return true
        end
    end

    return false
end

function TrashSlotServer.TryPlace(player, item)
    local slot = GetSlot(player)
    if slot == nil or not IsOwnedInventoryItem(player, item) then
        return false
    end

    local previous = slot:GetItem()
    if previous == item then
        return false
    end

    if not ParkItem(player, item) then
        return false
    end

    slot:SetItem(nil)
    if previous ~= nil and previous:IsValid() then
        previous:Remove()
    end
    slot:SetItem(item)
    return true
end

function TrashSlotServer.TryTake(player)
    local slot = GetSlot(player)
    if slot == nil then
        return false
    end

    local item = slot:GetItem()
    if item == nil or not item:IsValid()
        or item.components == nil
        or item.components.inventoryitem == nil then
        slot:SetItem(nil)
        return false
    end

    local inventory = player.components.inventory
    local count = GetStackSize(item)
    if inventory:CanAcceptCount(item, count) < count then
        return false
    end

    slot:SetItem(nil)
    if ReturnToInventory(player, item) then
        return true
    end

    item.components.inventoryitem:OnPutInInventory(player)
    slot:SetItem(item)
    return false
end

function TrashSlotServer.Clear(player)
    local slot = GetSlot(player)
    if slot == nil then
        return false
    end

    local item = slot:GetItem()
    slot:SetItem(nil)
    if item ~= nil and item:IsValid() then
        item:Remove()
        return true
    end

    return false
end

return TrashSlotServer
