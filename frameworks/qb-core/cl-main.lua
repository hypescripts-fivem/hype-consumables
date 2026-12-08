if Framework.Name ~= "qb-core" then return end

local function onPlayerLoaded()
    TriggerEvent("hype-consumables:client:player-loaded")
end

local function onPlayerUnload()
    TriggerEvent("hype-consumables:client:player-unloaded")
end

--- Event driven: qb-core sends the whole player data on every metadata change.
---@param data table
local function onPlayerDataSet(data)
    if GetInvokingResource() then return end

    local meta = data and data.metadata
    if not meta then return end

    SetNeedValue("hunger", meta.hunger)
    SetNeedValue("thirst", meta.thirst)

    if meta.isdead or meta.inlaststand then
        SuspendNeedEffects()
    else
        ResumeNeedEffects()
    end
end

--- Current hunger / thirst (0-100) and whether the player is dead or downed, nil when no character is loaded.
---@return number? hunger, number? thirst, boolean? dead
function Framework.Client.GetNeeds()
    if not LocalPlayer.state.isLoggedIn then return end

    local meta = exports["qb-core"]:GetCoreObject().Functions.GetPlayerData().metadata
    if not meta then return end

    return meta.hunger, meta.thirst, meta.isdead == true or meta.inlaststand == true
end

RegisterNetEvent("QBCore:Client:OnPlayerLoaded", onPlayerLoaded)
RegisterNetEvent("QBCore:Client:OnPlayerUnload", onPlayerUnload)
RegisterNetEvent("QBCore:Player:SetPlayerData", onPlayerDataSet)
