---@diagnostic disable: duplicate-set-field
if Framework.Name ~= "qbx_core" then return end

local QBX <const> = exports.qbx_core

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
    local Player = QBX:GetPlayer(playerId)
    return Player and Player.PlayerData.citizenid or nil
end

--- Returns the character name of a player.
---@param playerId number The player's server id.
---@return string name The character name, or the FiveM name when the player is not loaded.
function Framework.Server.GetCharacterName(playerId)
    local Player = QBX:GetPlayer(playerId)
    local info = Player and Player.PlayerData.charinfo
    return info and ("%s %s"):format(info.firstname, info.lastname) or GetPlayerName(playerId) or "?"
end

--- Adds hunger and thirst on the 0-100 scale, synced to the player state bag and the qbx metadata.
---@param playerId number The player's server id.
---@param hunger number Hunger to add (negative removes).
---@param thirst number Thirst to add (negative removes).
---@return nil
function Framework.Server.AddStatus(playerId, hunger, thirst)
    local qbxPlayer = QBX:GetPlayer(playerId)
    if not qbxPlayer then return end

    local state = Player(playerId).state

    if hunger ~= 0 then
        local value = clamp((state.hunger or 0) + hunger)
        state.hunger = value
        qbxPlayer.Functions.SetMetaData("hunger", value)
    end

    if thirst ~= 0 then
        local value = clamp((state.thirst or 0) + thirst)
        state.thirst = value
        qbxPlayer.Functions.SetMetaData("thirst", value)
    end
end
