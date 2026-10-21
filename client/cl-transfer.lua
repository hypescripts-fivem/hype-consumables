---@type { slot: integer|string, players: table[], index: integer, sending: boolean }?
local picking = nil

---@type { id: integer }?
local incoming = nil

local resultMessages <const> = {
    expired = "notify.offer_expired",
    player_left = "notify.offer_player_left",
}

--- Checks whether the player is picking someone to give food to.
---@return boolean picking
function IsPickingTransfer()
    return picking ~= nil
end

--- Checks whether the player has an incoming food offer.
---@return boolean hasOffer
function HasFoodOffer()
    return incoming ~= nil
end

--- Sends the selected player to the NUI.
---@return nil
local function sendPicker()
    if not picking then return end
    SendNUIMessage({ action = "nui/transfer:select", payload = { selected = picking.players[picking.index].id } })
end

--- Closes the player list.
---@return nil
local function closePicker()
    if not picking then return end
    picking = nil
    SendNUIMessage({ action = "nui/transfer:close" })
    RefreshFoodKeys()
end

--- Opens the nearby player list, or selects the next player when it is already open.
---@param slot integer|"session" The inventory slot, or "session" for the food being eaten.
---@return nil
function OpenFoodTransfer(slot)
    if picking then
        if picking.sending then return end
        picking.index = picking.index % #picking.players + 1
        return sendPicker()
    end

    local ok, result = lib.callback.await("hype-consumables:server:transferCandidates", false, slot)
    if not ok then return Notify("error." .. tostring(result), "error") end

    if #result.players == 0 then return Notify("error.no_players", "error") end

    picking = { slot = slot == "session" and slot or result.slot, players = result.players, index = 1, sending = false }

    SendNUIMessage({ action = "nui/transfer:open", payload = { food = result.food, players = result.players, selected = result.players[1].id, keys = GetFoodKeys() } })
    RefreshFoodKeys()
end

--- Sends the offer to the selected player.
---@return nil
local function confirm()
    if not picking or picking.sending then return end

    local current = picking
    current.sending = true

    local ok, result = lib.callback.await("hype-consumables:server:offer", false, current.slot, current.players[current.index].id)

    if picking ~= current then return end
    current.sending = false

    if not ok then return Notify("error." .. tostring(result), "error") end

    closePicker()
    Notify("notify.offer_sent", "inform")
end

--- Answers the incoming offer.
---@param accept boolean
---@return nil
local function respond(accept)
    if not incoming then return end

    TriggerServerEvent("hype-consumables:server:respond", incoming.id, accept)
    incoming = nil
    SendNUIMessage({ action = "nui/offer:hide" })
    RefreshFoodKeys()
end

--- Accept key: sends the offer while picking, otherwise accepts the incoming offer.
---@return nil
function AcceptFoodTransfer()
    if picking then return confirm() end
    respond(true)
end

--- Decline key: cancels picking, otherwise declines the incoming offer.
---@return nil
function DeclineFoodTransfer()
    if picking then return closePicker() end
    respond(false)
end

RegisterNetEvent("hype-consumables:client:offerReceived", function(offer)
    if incoming then respond(false) end

    incoming = { id = offer.id }
    SendNUIMessage({
        action = "nui/offer:show",
        payload = {
            id = offer.id,
            from = offer.from,
            fromName = offer.fromName,
            food = offer.food,
            timeout = offer.timeout,
            keys = GetFoodKeys(),
        },
    })
    RefreshFoodKeys()
end)

RegisterNetEvent("hype-consumables:client:offerClosed", function(id)
    if not incoming or incoming.id ~= id then return end

    incoming = nil
    SendNUIMessage({ action = "nui/offer:hide" })
    RefreshFoodKeys()
end)

RegisterNetEvent("hype-consumables:client:transferResult", function(reason)
    local message = resultMessages[reason]
    if message then Notify(message, "error") end
end)
