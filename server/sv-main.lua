--- Handles inventory moves of food: a locked item (pending offer) can't move, and moving an item
--- that is being eaten ends the consume session.
---@param payload MovePayload
---@return boolean allowed
local function onMove(payload)
    local sameInventory = payload.fromInventory == payload.toInventory and payload.action ~= "give"

    for _, item in ipairs(payload.items) do
        local keys = { item.metadata.foodId or ("%s:%s"):format(payload.fromInventory, item.slot) }
        if not item.metadata.foodId then keys[2] = ("%s:%s"):format(payload.toInventory, item.slot) end

        for _, key in ipairs(keys) do
            if IsFoodLocked(key) then
                if type(payload.source) == "number" then NotifyPlayer(payload.source, "error.busy", "error") end
                return false
            end
        end

        for _, key in ipairs(keys) do OnFoodMoved(key, sameInventory) end
    end

    return true
end

local handlers <const> = {
    create = PrepareFood,
    move = onMove,
    use = function(source, slot)
        TriggerClientEvent("hype-consumables:client:useFood", source, slot)
    end,
}

function RefreshFoodItems()
    local names = GetFoodNames()
    local missing = {}

    for _, name in ipairs(names) do
        if not Modules.Server.Inventory.ItemExists(name) then missing[#missing + 1] = name end
    end

    if #missing > 0 then
        print(("^3[hype-consumables] These foods are not registered in %s (see INSTALL): %s^0"):format(Modules.Server.Inventory.Name, table.concat(missing, ", ")))
    end

    Modules.Server.Inventory.RegisterItems(names, handlers)

    return names
end

CreateThread(function()
    LoadConsumableSettings()

    local names = RefreshFoodItems()

    InitDrops()

    Debug("info", "%s foods loaded (framework: %s)", #names, Framework.Name)
end)

RegisterNetEvent("hype-consumables:server:ready", function()
    local source = source
    if not Throttle(source, "ready", 10000) then return end

    SetTimeout(2000, function()
        if GetPlayerName(source) then pcall(CheckPlayerFood, source) end
    end)
end)

--- Returns a summary of the food in a player's slot (amount, expiry, ...).
---@param source number The player's server id.
---@param slot integer The inventory slot.
---@return table? summary Nil when the slot holds no food.
exports("GetFoodInfo", function(source, slot)
    local item, def = ReadFood(source, slot)
    return item and def and GetFoodSummary(def, item.metadata) or nil
end)

--- Checks whether an item is handled by this resource.
---@param name string The item name.
---@return boolean isFood
exports("IsFood", function(name)
    return GetFoodDef(name) ~= nil
end)
