---@diagnostic disable: duplicate-set-field
if Framework.Name ~= "qb-core" then return end

local QBCore <const> = exports["qb-core"]:GetCoreObject()

--- Clamps a status value to the 0-100 range.
---@param value number
---@return number
local function clamp(value)
    return math.max(0, math.min(100, value))
end

--- Returns the unique character identifier of a player.
---@param playerId number The player's server id.
---@return string? identifier The citizenid, or nil when the player is not loaded.
function Framework.Server.GetPlayerIdentifier(playerId)
    local Player = QBCore.Functions.GetPlayer(playerId)
    return Player and Player.PlayerData.citizenid or nil
end

--- Returns the character name of a player.
---@param playerId number The player's server id.
---@return string name The character name, or the FiveM name when the player is not loaded.
function Framework.Server.GetCharacterName(playerId)
    local Player = QBCore.Functions.GetPlayer(playerId)
    local info = Player and Player.PlayerData.charinfo
    return info and ("%s %s"):format(info.firstname, info.lastname) or GetPlayerName(playerId) or "?"
end

--- Adds hunger and thirst on the 0-100 scale through the qb metadata and refreshes the HUD.
---@param playerId number The player's server id.
---@param hunger number Hunger to add (negative removes).
---@param thirst number Thirst to add (negative removes).
---@return nil
function Framework.Server.AddStatus(playerId, hunger, thirst)
    local Player = QBCore.Functions.GetPlayer(playerId)
    if not Player then return end

    local meta = Player.PlayerData.metadata
    local newHunger = clamp((meta.hunger or 0) + hunger)
    local newThirst = clamp((meta.thirst or 0) + thirst)

    Player.Functions.SetMetaData("hunger", newHunger)
    Player.Functions.SetMetaData("thirst", newThirst)
    TriggerClientEvent("hud:client:UpdateNeeds", playerId, newHunger, newThirst)
end
