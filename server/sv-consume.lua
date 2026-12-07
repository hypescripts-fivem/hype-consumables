local Config <const> = require "config.config"

---@class ConsumeSession
---@field key string GetFoodKey (becomes the foodId once opened)
---@field name string
---@field slot integer Slot of the sealed package (until it is opened)
---@field createdAt integer Used to verify the sealed package
---@field foodId string?
---@field seq integer Last processed bite
---@field lastBite integer GetGameTimer
---@field lastResult table? Result returned when the same bite number arrives again

---@type table<number, ConsumeSession>
local sessions = {}

function CountEatingPlayers()
    local count = 0
    for _ in pairs(sessions) do count += 1 end
    return count
end

--- Ends a player's consume session.
---@param source number The player's server id.
---@param reason string? Reason sent to the client (nil = the client already knows).
---@return nil
function FinishEating(source, reason)
    if not sessions[source] then return end

    sessions[source] = nil
    if reason then TriggerClientEvent("hype-consumables:client:consumeEnded", source, reason) end
end

--- Ends every session of an item that was moved, given away or dropped. An opened food may move
--- inside its own inventory; a sealed package ends the session as soon as its slot changes.
---@param key string The food key (GetFoodKey).
---@param sameInventory boolean True when the item stayed in the same inventory.
---@return nil
function OnFoodMoved(key, sameInventory)
    for source, session in pairs(sessions) do
        if session.key == key and not (sameInventory and session.foodId) then
            FinishEating(source, "moved")
        end
    end
end

--- Resolves the current slot of the eaten item when the client sends "session" (give / drop while
--- eating). An opened food is looked up by id because it may have been moved in the inventory.
---@param source number The player's server id.
---@param slotId any A slot number or "session".
---@return integer? slot
function ResolveFoodSlot(source, slotId)
    if slotId ~= "session" then return slotId end

    local session = sessions[source]
    if not session then return nil end

    if session.foodId then
        local slot = FindFood(source, session.name, session.foodId)
        return slot and slot.slot
    end

    return session.slot
end

--- Opens a sealed package: gives it an id and splits one off the stack.
---@param source number The player's server id.
---@param slot FoodSlot The sealed package.
---@return FoodSlot? slot The opened item, or nil when there is no room for it.
local function open(source, slot)
    local metadata = table.clone(slot.metadata)
    metadata.foodId = NewFoodId()

    if slot.count <= 1 then
        Modules.Server.Inventory.SetMetadata(source, slot.slot, metadata)
        slot.metadata = metadata
        return slot
    end

    if not Modules.Server.Inventory.RemoveFromSlot(source, slot.name, 1, slot.slot) then return nil end

    if not Modules.Server.Inventory.AddItem(source, slot.name, 1, metadata) then
        Modules.Server.Inventory.AddItem(source, slot.name, 1, slot.metadata)
        return nil
    end

    return Modules.Server.Inventory.FindByMetadata(source, slot.name, { foodId = metadata.foodId })
end

--- Finds the item of a session: an opened food by id, a sealed package by slot.
---@param source number The player's server id.
---@param session ConsumeSession
---@return FoodSlot? slot
---@return FoodDef? def
local function locate(source, session)
    if session.foodId then
        return FindFood(source, session.name, session.foodId)
    end

    local slot, def = ReadFood(source, session.slot)
    if not slot or slot.name ~= session.name or slot.metadata.foodId or slot.metadata.createdAt ~= session.createdAt then
        return nil
    end

    return slot, def
end

--- Checks whether the food is spoiled and marks the metadata when needed.
---@param source number The player's server id.
---@param slot FoodSlot
---@param def FoodDef
---@return boolean spoiled
---@return boolean blocked True when spoiled food may not be eaten.
local function checkSpoiled(source, slot, def)
    if not IsFoodSpoiled(slot.metadata) then return false, false end

    if not slot.metadata.spoiled then
        DecorateFood(def, slot.metadata)
        Modules.Server.Inventory.SetMetadata(source, slot.slot, slot.metadata)
    end

    return true, not Config.Spoilage.allowConsume
end

lib.callback.register("hype-consumables:server:start", function(source, slotId)
    if not Throttle(source, "start") then return false, "cooldown" end

    local slot, def = ReadFood(source, slotId)
    if not slot or not def then return false, "invalid" end

    local key = GetFoodKey(source, slot)
    if IsFoodLocked(key) then return false, "busy" end

    local spoiled, blocked = checkSpoiled(source, slot, def)
    if blocked then return false, "spoiled_blocked" end

    if slot.metadata.amount <= 0 then
        Modules.Server.Inventory.RemoveFromSlot(source, slot.name, 1, slot.slot)
        return false, "empty"
    end

    FinishEating(source)

    sessions[source] = {
        key = key,
        name = slot.name,
        slot = slot.slot,
        createdAt = slot.metadata.createdAt,
        foodId = slot.metadata.foodId,
        seq = 0,
        lastBite = 0,
    }

    Debug("info", "%s started eating %s (%s)", source, slot.name, key)

    return true, { food = GetFoodSummary(def, slot.metadata), seq = 0, spoiled = spoiled }
end)

lib.callback.register("hype-consumables:server:bite", function(source, seq)
    local session = sessions[source]
    if not session then return false, "no_session" end
    if type(seq) ~= "number" then return false, "invalid" end

    if seq == session.seq and session.lastResult then return true, session.lastResult end
    if seq ~= session.seq + 1 then
        Suspicious(source, "Unexpected bite number %s (expected %s)", seq, session.seq + 1)
        return false, "invalid"
    end

    local def = GetFoodDef(session.name)
    if not def then return false, "invalid" end

    local now = GetGameTimer()
    if now - session.lastBite < def.biteTime * Config.Consume.minBiteRatio then return false, "too_fast" end

    local slot = locate(source, session)

    if not slot then
        FinishEating(source)
        return false, "moved"
    end

    if IsFoodLocked(session.key) then return false, "busy" end

    local spoiled, blocked = checkSpoiled(source, slot, def)
    if blocked then
        FinishEating(source)
        return false, "spoiled_blocked"
    end

    if not session.foodId then
        slot = open(source, slot)
        if not slot then
            FinishEating(source)
            return false, "no_space"
        end

        session.foodId = slot.metadata.foodId
        session.key = slot.metadata.foodId
        session.slot = slot.slot
    end

    local metadata = slot.metadata
    local bite = GetNextBite(def, metadata.amount)
    local remaining = math.max(0, metadata.amount - bite)

    if bite <= 0 then
        Modules.Server.Inventory.RemoveFromSlot(source, slot.name, 1, slot.slot)
        FinishEating(source)
        return false, "empty"
    end

    metadata.amount = remaining

    if remaining <= 0 then
        if not Modules.Server.Inventory.RemoveFromSlot(source, slot.name, 1, slot.slot) then
            FinishEating(source)
            return false, "moved"
        end

        if def.emptyItem then Modules.Server.Inventory.AddItem(source, def.emptyItem, 1) end
    else
        DecorateFood(def, metadata)
        Modules.Server.Inventory.SetMetadata(source, slot.slot, metadata)
    end

    local hunger, thirst = GetFoodNutrition(def, bite)

    if spoiled then
        hunger *= Config.Spoilage.nutritionMultiplier
        thirst *= Config.Spoilage.nutritionMultiplier
        TriggerClientEvent("hype-consumables:client:spoiledBite", source, Config.Spoilage.healthLossPerBite)
    end

    Framework.Server.AddStatus(source, hunger, thirst)

    session.seq = seq
    session.lastBite = now
    session.lastResult = {
        food = GetFoodSummary(def, metadata),
        consumed = bite,
        finished = remaining <= 0,
        seq = seq,
    }

    if remaining <= 0 then FinishEating(source) end

    Debug("success", "%s bite #%s: %s -%s (left %s), hunger +%.2f thirst +%.2f", source, seq, def.name, bite, remaining, hunger, thirst)

    return true, session.lastResult
end)

RegisterNetEvent("hype-consumables:server:stop", function()
    FinishEating(source)
end)

AddEventHandler("playerDropped", function()
    sessions[source] = nil
end)
