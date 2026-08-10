return function(getModRPC, sendModRPCToServer)
    local TrashSlotClient = {}

    local function Send(name, ...)
        sendModRPCToServer(getModRPC("trash_slot", name), ...)
    end

    function TrashSlotClient.Place(item)
        if item ~= nil and item:IsValid() then
            Send("PLACE", item)
        end
    end

    function TrashSlotClient.Take()
        Send("TAKE")
    end

    function TrashSlotClient.Clear()
        Send("CLEAR")
    end

    return TrashSlotClient
end
