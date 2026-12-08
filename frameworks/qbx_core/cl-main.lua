if Framework.Name ~= "qbx_core" then return end

local downed = { isdead = false, inlaststand = false }

local function onPlayerLoaded()
    TriggerEvent("hype-consumables:client:player-loaded")
end

local function onPlayerLoggedOut()
    TriggerEvent("hype-consumables:client:player-unloaded")
end

---@param key "isdead"|"inlaststand"
---@param value boolean?
local function updateDowned(key, value)
    downed[key] = value == true

    if downed.isdead or downed.inlaststand then
        SuspendNeedEffects()
    else
        ResumeNeedEffects()
    end
end

--- Event driven: qbx_core sends this on every SetMetaData (hunger / thirst drain, eating, death ...),
--- so no loop is needed to watch the values.
---@param key string
---@param value any
local function onMetaDataSet(key, _, value)
    if GetInvokingResource() then return end

    if key == "hunger" or key == "thirst" then return SetNeedValue(key, value) end
    if downed[key] ~= nil then updateDowned(key, value) end
end

--- Current hunger / thirst (0-100) and whether the player is dead or downed, nil when no character is loaded.
---@return number? hunger, number? thirst, boolean? dead
function Framework.Client.GetNeeds()
    if not LocalPlayer.state.isLoggedIn then return end

    local data = exports.qbx_core:GetPlayerData()
    local meta = data and data.metadata
    if not meta then return end

    downed.isdead, downed.inlaststand = meta.isdead == true, meta.inlaststand == true
    return meta.hunger, meta.thirst, downed.isdead or downed.inlaststand
end

RegisterNetEvent("QBCore:Client:OnPlayerLoaded", onPlayerLoaded)
RegisterNetEvent("qbx_core:client:playerLoggedOut", onPlayerLoggedOut)
RegisterNetEvent("qbx_core:client:onSetMetaData", onMetaDataSet)
