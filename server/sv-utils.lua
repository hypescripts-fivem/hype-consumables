local Config <const> = require "config.config"

---@type table<string, { kind: string, source: number }>
local locks = {}

---@type table<number, table<string, integer>>
local lastAction = {}

--- Locks a food item until another action (e.g. a transfer) finishes.
---@param key string The food key (GetFoodKey).
---@param kind string The action holding the lock.
---@param source number The player holding the lock.
---@return boolean locked False when the item is already locked.
function LockFood(key, kind, source)
    if locks[key] then return false end
    locks[key] = { kind = kind, source = source }
    return true
end

--- Releases a lock held by the given action.
---@param key string The food key (GetFoodKey).
---@param kind string The action holding the lock.
---@return nil
function UnlockFood(key, kind)
    if locks[key] and locks[key].kind == kind then locks[key] = nil end
end

--- Checks whether a food item is locked.
---@param key string The food key (GetFoodKey).
---@return boolean locked
function IsFoodLocked(key)
    return locks[key] ~= nil
end

--- Blocks the same player from repeating an action within `ms`.
---@param source number The player's server id.
---@param action string The action name.
---@param ms integer? Minimum delay, defaults to Config.RateLimit.callbacks.
---@return boolean allowed
function Throttle(source, action, ms)
    local now = GetGameTimer()
    local actions = lastAction[source]

    if not actions then
        actions = {}
        lastAction[source] = actions
    end

    if actions[action] and now - actions[action] < (ms or Config.RateLimit.callbacks) then
        return false
    end

    actions[action] = now
    return true
end

--- Sends a localised notification to a player.
---@param source number The player's server id.
---@param key string The locale key (notify.* / error.*).
---@param notifyType "success"|"error"|"inform"|"warning"?
---@param ... any Locale arguments.
---@return nil
function NotifyPlayer(source, key, notifyType, ...)
    TriggerClientEvent("hype-consumables:client:notify", source, key, notifyType or "inform", { ... })
end

--- Logs a request that the server rejected as suspicious.
---@param source number The player's server id.
---@param message string A string.format pattern.
---@param ... any Format arguments.
---@return nil
function Suspicious(source, message, ...)
    local ok, text = pcall(string.format, message, ...)
    print(("^3[hype-consumables] Suspicious request from ^7%s (%s): %s^0"):format(GetPlayerName(source) or "?", source, ok and text or message))
end

--- Returns the server side position of a player (OneSync).
---@param source number The player's server id.
---@return vector3? coords
function GetPlayerCoords(source)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

AddEventHandler("playerDropped", function()
    lastAction[source] = nil
end)
