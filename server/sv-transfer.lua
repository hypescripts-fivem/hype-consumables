local Config <const> = require "config.config"

---@class FoodOffer
---@field id integer
---@field from number
---@field to number
---@field name string
---@field slot integer
---@field key string
---@field createdAt integer
---@field amount number

---@type table<integer, FoodOffer>
local offers = {}
local nextId = 0

--- Returns the first offer that matches the predicate.
---@param predicate fun(offer: FoodOffer): boolean
---@return FoodOffer? offer
local function findOffer(predicate)
    for _, offer in pairs(offers) do
        if predicate(offer) then return offer end
    end
end

--- Closes an offer, releases the item lock and informs both players.
---@param offer FoodOffer
---@param reason string? Result sent to the giver.
---@return nil
local function close(offer, reason)
    if offers[offer.id] ~= offer then return end

    offers[offer.id] = nil
    UnlockFood(offer.key, "transfer")

    TriggerClientEvent("hype-consumables:client:offerClosed", offer.to, offer.id)
    TriggerClientEvent("hype-consumables:client:transferResult", offer.from, reason or "closed")
end

--- Checks whether two players are within transfer distance.
---@param a number The first player's server id.
---@param b number The second player's server id.
---@return boolean inRange
local function withinRange(a, b)
    local ca, cb = GetPlayerCoords(a), GetPlayerCoords(b)
    return ca and cb and #(ca - cb) <= Config.Transfer.distance + 0.5 or false
end

lib.callback.register("hype-consumables:server:transferCandidates", function(source, slotId)
    if not Throttle(source, "candidates") then return false, "cooldown" end

    local slot, def = ReadFood(source, ResolveFoodSlot(source, slotId))
    if not slot or not def then return false, "invalid" end

    local origin = GetPlayerCoords(source)
    if not origin then return false, "invalid" end

    local players = {}

    for _, id in ipairs(GetPlayers()) do
        local target = tonumber(id) --[[@as number]]
        local coords = target ~= source and GetPlayerCoords(target)

        if coords then
            local distance = #(origin - coords)
            if distance <= Config.Transfer.distance then
                players[#players + 1] = {
                    id = target,
                    name = Config.Transfer.showNames and Framework.Server.GetCharacterName(target) or nil,
                    distance = math.floor(distance * 10 + 0.5) / 10,
                }
            end
        end
    end

    table.sort(players, function(a, b) return a.distance < b.distance end)

    return true, { food = GetFoodSummary(def, slot.metadata), slot = slot.slot, players = players }
end)

lib.callback.register("hype-consumables:server:offer", function(source, slotId, target)
    if not Throttle(source, "offer", Config.Transfer.cooldown * 1000) then return false, "cooldown" end

    target = tonumber(target)
    if not target or target == source then return false, "invalid_target" end
    if not GetPlayerName(target) then return false, "invalid_target" end
    if not withinRange(source, target) then return false, "too_far" end

    if findOffer(function(o) return o.from == source end) then return false, "pending" end
    if findOffer(function(o) return o.to == target end) then return false, "target_busy" end

    local slot, def = ReadFood(source, ResolveFoodSlot(source, slotId))
    if not slot or not def then return false, "invalid" end

    local key = GetFoodKey(source, slot)
    if not LockFood(key, "transfer", source) then return false, "busy" end

    OnFoodMoved(key, false)

    nextId += 1

    local offer = {
        id = nextId,
        from = source,
        to = target,
        name = slot.name,
        slot = slot.slot,
        key = key,
        createdAt = slot.metadata.createdAt,
        amount = slot.metadata.amount,
    }

    offers[offer.id] = offer

    TriggerClientEvent("hype-consumables:client:offerReceived", target, {
        id = offer.id,
        from = source,
        fromName = Config.Transfer.showNames and Framework.Server.GetCharacterName(source) or nil,
        food = GetFoodSummary(def, slot.metadata),
        timeout = Config.Transfer.timeout,
    })

    SetTimeout(Config.Transfer.timeout * 1000, function()
        close(offer, "expired")
    end)

    Debug("info", "Offer #%s: %s -> %s (%s, %s)", offer.id, source, target, slot.name, key)

    return true, offer.id
end)

--- Moves the offered item from the giver to the receiver. The item is removed from the giver first
--- and handed back when adding it fails; nothing yields in between, so it can't exist twice.
---@param offer FoodOffer
---@return boolean success
---@return string? reason
local function perform(offer)
    if not withinRange(offer.from, offer.to) then return false, "too_far" end

    local slot = Modules.Server.Inventory.GetSlot(offer.from, offer.slot)

    if not slot
        or slot.name ~= offer.name
        or GetFoodKey(offer.from, slot) ~= offer.key
        or slot.metadata.createdAt ~= offer.createdAt
        or slot.metadata.amount ~= offer.amount then
        return false, "changed"
    end

    local metadata = slot.metadata

    if not Modules.Server.Inventory.CanCarry(offer.to, offer.name, 1, metadata) then return false, "no_space" end

    if not Modules.Server.Inventory.RemoveFromSlot(offer.from, offer.name, 1, slot.slot) then return false, "changed" end

    if not Modules.Server.Inventory.AddItem(offer.to, offer.name, 1, metadata) then
        Modules.Server.Inventory.AddItem(offer.from, offer.name, 1, metadata)
        return false, "no_space"
    end

    return true
end

RegisterNetEvent("hype-consumables:server:respond", function(offerId, accept)
    local source = source
    local offer = offers[offerId]

    if not offer or offer.to ~= source then return end

    if not accept then
        NotifyPlayer(offer.from, "notify.offer_declined", "error")
        return close(offer, "declined")
    end

    local ok, reason = perform(offer)

    if ok then
        NotifyPlayer(offer.from, "notify.given", "success")
        NotifyPlayer(offer.to, "notify.received", "success")
        Debug("success", "Offer #%s completed", offer.id)
        return close(offer, "accepted")
    end

    NotifyPlayer(offer.to, "error." .. reason, "error")
    NotifyPlayer(offer.from, "error." .. reason, "error")
    close(offer, reason)
end)

AddEventHandler("playerDropped", function()
    local dropped = source

    for _, offer in pairs(offers) do
        if offer.from == dropped or offer.to == dropped then close(offer, "player_left") end
    end
end)
