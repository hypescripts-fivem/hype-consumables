-- Low hunger / thirst effects. Event driven: the framework modules call SetNeedValue / SuspendNeedEffects /
-- ResumeNeedEffects when the values change (qbx_core:client:onSetMetaData, QBCore:Player:SetPlayerData,
-- esx_status:onTick). The only thread runs while the active stage has dizzy falls, one check per second.

local Config <const> = require "config.config"

local NEEDS <const> = { "hunger", "thirst" }
local STAGES <const> = { "severe", "mild" } -- worst first
local RANK <const> = { mild = 1, severe = 2 }
local RETRY_MS <const> = 5000
local FALL_CHECK_MS <const> = 1000

local values = { hunger = nil, thirst = nil }
local dead = false
local active = nil -- { need, stage, rank, profile, value }
local fallProfile = nil
local fallToken = 0
local current = { screen = nil, timecycle = nil, strength = nil, walk = nil, shake = nil, amplitude = nil }
local failedWalks = {}

---@param value any
---@return string? name The effect name, nil when empty.
local function effectName(value)
    if type(value) ~= "string" or value == "" then return end
    return value
end

---@param effect string? Looped screen effect, nil / "" stops it.
local function setScreen(effect)
    effect = effectName(effect)
    if effect == current.screen then return end

    if current.screen then AnimpostfxStop(current.screen) end
    current.screen = effect
    if effect then AnimpostfxPlay(effect, 0, true) end
end

local function clearTimecycle()
    if not current.timecycle then return end
    current.timecycle, current.strength = nil, nil
    ClearTimecycleModifier()
end

---@param modifier string? Timecycle modifier, nil / "" clears it.
---@param strength number? 0.0 - 1.0
local function setTimecycle(modifier, strength)
    modifier = effectName(modifier)
    if not modifier then return clearTimecycle() end

    strength = (tonumber(strength) or 1.0) + 0.0
    if modifier == current.timecycle and strength == current.strength then return end

    current.timecycle, current.strength = modifier, strength
    SetTimecycleModifier(modifier)
    SetTimecycleModifierStrength(strength)
end

local function resetWalk()
    if not current.walk then return end
    current.walk = nil
    ResetPedMovementClipset(cache.ped, 1.0)
end

---@param clipset string? Walk clipset, nil / "" resets to the normal walk.
local function setWalk(clipset)
    clipset = effectName(clipset)
    if clipset == current.walk then return end
    if not clipset or failedWalks[clipset] then return resetWalk() end

    local ok = pcall(lib.requestAnimSet, clipset, 5000)
    if not ok or not HasAnimSetLoaded(clipset) then
        failedWalks[clipset] = true
        Debug("warning", "Needs: walk clipset '%s' could not be loaded", clipset)
        return resetWalk()
    end

    current.walk = clipset
    SetPedMovementClipset(cache.ped, clipset, 1.0)
    RemoveAnimSet(clipset)
end

local function stopShake()
    if not current.shake then return end
    current.shake, current.amplitude = nil, nil
    StopGameplayCamShaking(true)
end

---@param shakeType string? Camera shake name, nil / "" stops it.
---@param amplitude number? 0.0 - 5.0, 0 stops it.
local function setShake(shakeType, amplitude)
    shakeType = effectName(shakeType)
    amplitude = (tonumber(amplitude) or 0) + 0.0
    if not shakeType or amplitude <= 0 then return stopShake() end
    if shakeType == current.shake and amplitude == current.amplitude then return end

    StopGameplayCamShaking(true)
    current.shake, current.amplitude = shakeType, amplitude
    ShakeGameplayCam(shakeType, amplitude)
end

---@param profile table The stage profile from Config.Needs.
local function applyProfile(profile)
    setScreen(profile.screen)
    setTimecycle(profile.timecycle, profile.timecycleStrength)
    setWalk(profile.walk)
    setShake(profile.shake, profile.shakeAmplitude)
end

local function clearEffects()
    setScreen(nil)
    clearTimecycle()
    resetWalk()
    stopShake()
end

---@param profile table
---@return integer? ms Random time until the next fall, nil when the stage has no falls.
local function nextFallDelay(profile)
    local max = tonumber(profile.fallMax) or 0
    if max <= 0 then return end

    local min = tonumber(profile.fallMin) or 0
    if min <= 0 or min > max then min = max end

    return math.random(math.floor(min), math.floor(max)) * 1000
end

---@return boolean fell
local function tryFall()
    local ped = cache.ped
    if IsPedInAnyVehicle(ped, false) or IsPedSwimming(ped) or IsPedFalling(ped) then return false end
    if IsPedRagdoll(ped) or IsEntityDead(ped) or IsPedCuffed(ped) or IsEating() then return false end

    SetPedToRagdoll(ped, 2000, 2500, 0, false, false, false)
    return true
end

--- Runs until fallToken changes (stage changed / effects cleared).
local function fallLoop()
    local token = fallToken
    local nextFall = GetGameTimer() + (nextFallDelay(fallProfile) or RETRY_MS)

    while token == fallToken do
        if GetGameTimer() >= nextFall then
            local delay = tryFall() and nextFallDelay(fallProfile) or RETRY_MS
            nextFall = GetGameTimer() + delay
        end

        Wait(FALL_CHECK_MS)
    end
end

local function stopFalls()
    fallToken += 1
    fallProfile = nil
end

---@param profile table
local function startFalls(profile)
    stopFalls()
    if not nextFallDelay(profile) then return end

    fallProfile = profile
    CreateThread(fallLoop)
end

---@param need "hunger"|"thirst"
---@return table? stage { need, stage, rank, profile, value }, nil when the need is fine or its effects are off.
local function stageOf(need)
    local cfg, value = Config.Needs[need], values[need]
    if not cfg or not cfg.enabled or not value then return end

    for _, stage in ipairs(STAGES) do
        local profile = cfg[stage]
        if profile and value < (tonumber(profile.below) or 0) then
            return { need = need, stage = stage, rank = RANK[stage], profile = profile, value = value }
        end
    end
end

---@return table? stage The worse stage of hunger and thirst.
local function findWorstStage()
    if not Config.Needs.enabled or dead then return end

    local worst = nil
    for _, need in ipairs(NEEDS) do
        local stage = stageOf(need)
        if stage and (not worst or stage.rank > worst.rank or (stage.rank == worst.rank and stage.value < worst.value)) then
            worst = stage
        end
    end

    return worst
end

---@param previous table?
---@param stage table
local function announceStage(previous, stage)
    if previous and previous.need == stage.need and previous.rank >= stage.rank then return end

    Notify(("notify.needs_%s_%s"):format(stage.need, stage.stage), "warning")
    Debug("info", "Needs: %s %s (%s)", stage.need, stage.stage, stage.value)
end

--- Re-evaluates the stage and applies its effects. The setters skip unchanged values, so this is cheap
--- when nothing changed.
local function refreshEffects()
    local previous, stage = active, findWorstStage()
    active = stage

    if not stage then
        if not previous then return end
        stopFalls()
        clearEffects()
        Debug("info", "Needs: effects cleared")
        return
    end

    applyProfile(stage.profile)

    if previous and previous.need == stage.need and previous.stage == stage.stage then return end

    startFalls(stage.profile)
    announceStage(previous, stage)
end

local function loadNeeds()
    local getNeeds = Framework.Client.GetNeeds
    if not getNeeds then return end

    local hunger, thirst, isDead = getNeeds()
    if hunger == nil and thirst == nil then return end

    values.hunger, values.thirst, dead = tonumber(hunger), tonumber(thirst), isDead == true
    refreshEffects()
end

local function onPlayerUnloaded()
    values.hunger, values.thirst, dead = nil, nil, false
    refreshEffects()
end

---@param hunger number? 0-100
---@param thirst number? 0-100
local function onNeedsChanged(hunger, thirst)
    SetNeedValue("hunger", hunger)
    SetNeedValue("thirst", thirst)
end

--- The walk clipset belongs to the ped, so it is set again on the new ped.
local function reapplyWalk()
    local walk = current.walk
    if not walk then return end

    current.walk = nil
    setWalk(walk)
end

local function onPedChanged()
    if not current.walk then return end
    SetTimeout(0, reapplyWalk) -- ox_lib updates cache.ped right after the callbacks
end

---@param resource string
local function onResourceStop(resource)
    if resource ~= cache.resource then return end
    stopFalls()
    clearEffects()
end

--- Called by the framework modules when hunger or thirst changes.
---@param need "hunger"|"thirst"
---@param value number? 0-100
function SetNeedValue(need, value)
    value = tonumber(value)
    if value == nil or values[need] == value then return end

    values[need] = value
    refreshEffects()
end

--- Called by the framework modules when the player dies or goes down: no effects while dead.
function SuspendNeedEffects()
    if dead then return end
    dead = true
    refreshEffects()
end

--- Called by the framework modules when the player is up again.
function ResumeNeedEffects()
    if not dead then return end
    dead = false
    refreshEffects()
end

--- Called after the admin panel settings are applied: effects and fall timings may have changed.
function ReloadNeedEffects()
    refreshEffects()
    if active then startFalls(active.profile) end
end

AddEventHandler("hype-consumables:client:player-loaded", loadNeeds)
AddEventHandler("hype-consumables:client:player-unloaded", onPlayerUnloaded)
-- Standalone servers / custom status scripts: TriggerEvent("hype-consumables:client:needs-changed", hunger, thirst)
AddEventHandler("hype-consumables:client:needs-changed", onNeedsChanged)
AddEventHandler("onResourceStop", onResourceStop)
lib.onCache("ped", onPedChanged)

CreateThread(loadNeeds)
