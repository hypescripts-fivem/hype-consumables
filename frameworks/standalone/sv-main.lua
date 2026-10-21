---@diagnostic disable: duplicate-set-field
if Framework.Name ~= "standalone" then return end

--- Returns the license identifier of a player.
---@param playerId number The player's server id.
---@return string? identifier The license2 / license identifier, or nil when none is found.
function Framework.Server.GetPlayerIdentifier(playerId)
    local id = tostring(playerId)
    return GetPlayerIdentifierByType(id, "license2") or GetPlayerIdentifierByType(id, "license")
end

--- Returns the FiveM name of a player.
---@param playerId number The player's server id.
---@return string name
function Framework.Server.GetCharacterName(playerId)
    return GetPlayerName(playerId) or "?"
end

--- Standalone servers have no built-in hunger / thirst, so the change is forwarded as the
--- server event "hype-consumables:server:addStatus" for a status or HUD resource to apply.
---@param playerId number The player's server id.
---@param hunger number Hunger to add on the 0-100 scale (negative removes).
---@param thirst number Thirst to add on the 0-100 scale (negative removes).
---@return nil
function Framework.Server.AddStatus(playerId, hunger, thirst)
    TriggerEvent("hype-consumables:server:addStatus", playerId, hunger, thirst)
end
