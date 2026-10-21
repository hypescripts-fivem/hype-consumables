---@diagnostic disable: duplicate-set-field
if Framework.Name ~= "es_extended" then return end

local ESX <const> = exports.es_extended:getSharedObject()

local STATUS_SCALE <const> = 10000

--- Returns the unique character identifier of a player.
---@param playerId number The player's server id.
---@return string? identifier The ESX identifier, or nil when the player is not loaded.
function Framework.Server.GetPlayerIdentifier(playerId)
    local xPlayer = ESX.GetPlayerFromId(playerId)
    return xPlayer and xPlayer.identifier or nil
end

--- Returns the character name of a player.
---@param playerId number The player's server id.
---@return string name The character name, or the FiveM name when the player is not loaded.
function Framework.Server.GetCharacterName(playerId)
    local xPlayer = ESX.GetPlayerFromId(playerId)
    return xPlayer and xPlayer.getName() or GetPlayerName(playerId) or "?"
end

--- Sends a single status change to esx_status.
---@param playerId number The player's server id.
---@param name "hunger"|"thirst" The esx_status name.
---@param value number Amount on the 0-100 scale (negative removes).
---@return nil
local function changeStatus(playerId, name, value)
    if value > 0 then
        TriggerClientEvent("esx_status:add", playerId, name, math.floor(value * STATUS_SCALE))
    elseif value < 0 then
        TriggerClientEvent("esx_status:remove", playerId, name, math.floor(-value * STATUS_SCALE))
    end
end

--- Adds hunger and thirst through esx_status, which runs on the client, uses a 0 - 1,000,000
--- scale and applies the limits itself.
---@param playerId number The player's server id.
---@param hunger number Hunger to add on the 0-100 scale (negative removes).
---@param thirst number Thirst to add on the 0-100 scale (negative removes).
---@return nil
function Framework.Server.AddStatus(playerId, hunger, thirst)
    changeStatus(playerId, "hunger", hunger)
    changeStatus(playerId, "thirst", thirst)
end
