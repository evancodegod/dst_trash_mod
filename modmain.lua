local GLOBAL = GLOBAL
local MODNAME = "trash_slot"
local require = GLOBAL.require
local TrashSlotServer = require("trash_slot_server")

AddReplicableComponent("trash_slot")

AddPlayerPostInit(function(inst)
    if GLOBAL.TheWorld.ismastersim and inst.components.trash_slot == nil then
        inst:AddComponent("trash_slot")
    end
end)

AddModRPCHandler(MODNAME, "PLACE", function(player, item)
    TrashSlotServer.TryPlace(player, item)
end)

AddModRPCHandler(MODNAME, "TAKE", function(player)
    TrashSlotServer.TryTake(player)
end)

AddModRPCHandler(MODNAME, "CLEAR", function(player)
    TrashSlotServer.Clear(player)
end)

if not GLOBAL.TheNet:IsDedicated() then
    local TrashSlotClientFactory = require("trash_slot_client")
    local TrashSlotUI = require("trash_slot_ui")
    local TrashSlotClient = TrashSlotClientFactory(GetModRPC, SendModRPCToServer)
    TrashSlotUI.Install(TrashSlotClient, AddClassPostConstruct)
end
