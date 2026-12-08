if Framework.Name ~= "es_extended" then return end

local function onPlayerLoaded()
    TriggerEvent("hype-consumables:client:player-loaded")
end

local function onPlayerLogout()
    TriggerEvent("hype-consumables:client:player-unloaded")
end

--- esx_status reports every status on each tick; SetNeedValue ignores unchanged values.
---@param statuses { name: string, val: number, percent: number? }[]
local function onStatusTick(statuses)
    for _, status in ipairs(statuses) do
        if status.name == "hunger" or status.name == "thirst" then
            SetNeedValue(status.name, status.percent or status.val / 10000)
        end
    end
end

local function onPlayerDeath()
    SuspendNeedEffects()
end

local function onPlayerSpawn()
    ResumeNeedEffects()
end

RegisterNetEvent("esx:playerLoaded", onPlayerLoaded)
RegisterNetEvent("esx:onPlayerLogout", onPlayerLogout)
AddEventHandler("esx_status:onTick", onStatusTick)
AddEventHandler("esx:onPlayerDeath", onPlayerDeath)
AddEventHandler("esx:onPlayerSpawn", onPlayerSpawn)
