local Config <const> = require "config.config"

local Consume <const> = Config.Consume

---@class ClientSession
---@field name string
---@field def FoodDef
---@field food table Summary from the server (display only)
---@field seq integer
---@field biting boolean
---@field prop integer?
---@field ending boolean

---@type ClientSession?
local session = nil

--- Pushes the current session state to the NUI.
---@return nil
local function update()
    if not session then return end
    SendNUIMessage({ action = "nui/consume:update", payload = { food = session.food, biting = session.biting } })
end

--- Runs an ox_lib request without letting an invalid / missing asset error out.
---@param fn function lib.requestModel / lib.requestAnimDict
---@param asset string|number The asset to request.
---@return any? result The loaded asset, or nil when it failed.
local function request(fn, asset)
    local ok, result = pcall(fn, asset, 5000)
    return ok and result or nil
end

--- Attaches the food prop to the player's hand.
---@param def FoodDef
---@return integer? entity
local function attachProp(def)
    local prop = def.prop
    if not prop or not IsModelInCdimage(joaat(prop.model)) then return nil end

    local model = request(lib.requestModel, prop.model)
    if not model then return nil end

    local ped = cache.ped
    local coords = GetEntityCoords(ped)
    local entity = CreateObject(model, coords.x, coords.y, coords.z + 0.2, true, true, false)

    AttachEntityToEntity(entity, ped, GetPedBoneIndex(ped, prop.bone),
        prop.pos.x, prop.pos.y, prop.pos.z, prop.rot.x, prop.rot.y, prop.rot.z,
        true, true, false, true, 1, true)

    SetModelAsNoLongerNeeded(model)
    return entity
end

--- Deletes the prop of the current session.
---@return nil
local function clearProp()
    if session and session.prop and DoesEntityExist(session.prop) then
        DetachEntity(session.prop, true, false)
        DeleteEntity(session.prop)
    end
    if session then session.prop = nil end
end

--- Stops the eating animation of a food.
---@param def FoodDef
---@return nil
local function stopAnim(def)
    local anim = def.animation
    if anim then StopAnimTask(cache.ped, anim.dict, anim.clip, 1.0) end
end

--- Ends the current consume session.
---@param reason string? Locale key of the notification (notify.* / error.*).
---@param notifyServer boolean? Also tell the server.
---@return nil
function StopEating(reason, notifyServer)
    if not session or session.ending then return end
    session.ending = true

    local def = session.def
    stopAnim(def)
    clearProp()
    session = nil

    RefreshFoodKeys()
    SendNUIMessage({ action = "nui/consume:hide" })

    if notifyServer then TriggerServerEvent("hype-consumables:server:stop") end
    if reason then Notify(reason, reason:find("^error") and "error" or "inform") end
end

--- Checks whether the player can no longer keep eating.
---@return boolean interrupted
local function interrupted()
    local ped = cache.ped
    if IsEntityDead(ped) or IsPedCuffed(ped) then return true end
    if Consume.cancelOnRagdoll and (IsPedRagdoll(ped) or IsPedSwimming(ped) or IsPedFalling(ped)) then return true end
    if not Consume.allowInVehicle and cache.vehicle then return true end
    return false
end

--- Disables attacking, aiming and melee (and sprinting unless allowed) for the current frame.
---@return nil
local function disableControls()
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 140, true)
    DisableControlAction(0, 141, true)
    DisableControlAction(0, 142, true)
    DisableControlAction(0, 257, true)
    DisableControlAction(0, 263, true)
    DisablePlayerFiring(cache.playerId, true)
    if not Consume.allowSprint then DisableControlAction(0, 21, true) end
end

--- Plays one bite, asks the server to apply it and shows the result.
---@param current ClientSession
---@return nil
local function bite(current)
    local def = current.def
    local anim = def.animation

    current.biting = true
    update()

    if anim and request(lib.requestAnimDict, anim.dict) then
        TaskPlayAnim(cache.ped, anim.dict, anim.clip, 3.0, 3.0, def.biteTime, anim.flag, 0.0, false, false, false)
        RemoveAnimDict(anim.dict)
    end

    local endsAt = GetGameTimer() + def.biteTime

    while session == current and GetGameTimer() < endsAt do
        if interrupted() then return StopEating("notify.interrupted", true) end
        disableControls()
        Wait(0)
    end

    if session ~= current then return end

    stopAnim(def)

    local ok, result = lib.callback.await("hype-consumables:server:bite", false, current.seq + 1)

    if session ~= current then return end
    current.biting = false

    if not ok then
        if result == "too_fast" then return update() end
        return StopEating(result == "moved" and "notify.moved" or ("error." .. tostring(result)), result ~= "moved" and result ~= "no_session")
    end

    current.seq = result.seq
    current.food = result.food

    if result.finished then return StopEating("notify.finished") end

    update()
end

--- Takes the next bite of the current session.
---@return nil
function TakeBite()
    local current = session
    if not current or current.biting then return end
    CreateThread(function() bite(current) end)
end

--- Watches the player between bites (death, ragdoll, ...).
---@param current ClientSession
---@return nil
local function watch(current)
    CreateThread(function()
        while session == current do
            if not current.biting and interrupted() then
                StopEating("notify.interrupted", true)
                break
            end
            Wait(250)
        end
    end)
end

--- Starts eating the used item, or takes another bite when the same food is already being eaten.
---@param slot { name: string, slot: integer, metadata: table }? The ox_inventory slot data.
---@return nil
function UseFood(slot)
    if not slot then return end

    if session then
        if session.name == slot.name then return TakeBite() end
        return Notify("error.already_eating", "error")
    end

    local def = GetFoodDef(slot.name)
    if not def then return end

    if IsEntityDead(cache.ped) or IsPedCuffed(cache.ped) then return end
    if not Consume.allowInVehicle and cache.vehicle then return Notify("error.in_vehicle", "error") end

    local ok, result = lib.callback.await("hype-consumables:server:start", false, slot.slot)

    if not ok then
        return Notify("error." .. tostring(result), "error")
    end

    if session then return end

    local current = {
        name = slot.name,
        def = def,
        food = result.food,
        seq = result.seq,
        biting = false,
        ending = false,
    }

    session = current
    current.prop = attachProp(def)

    RefreshFoodKeys()
    SendNUIMessage({ action = "nui/consume:show", payload = { food = current.food, biting = false, keys = GetFoodKeys() } })

    if result.spoiled then Notify("notify.spoiled_warning", "warning") end

    watch(current)
    if Consume.biteOnStart then TakeBite() end
end

--- Checks whether the player is eating.
---@return boolean eating
function IsEating()
    return session ~= nil
end

RegisterNetEvent("hype-consumables:client:consumeEnded", function(reason)
    StopEating(reason == "moved" and "notify.moved" or nil, false)
end)

RegisterNetEvent("hype-consumables:client:spoiledBite", function(healthLoss)
    if type(healthLoss) ~= "number" or healthLoss <= 0 then return end

    local ped = cache.ped
    SetEntityHealth(ped, math.max(101, GetEntityHealth(ped) - math.floor(healthLoss)))
    ShakeGameplayCam("SMALL_EXPLOSION_SHAKE", 0.05)
end)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= cache.resource or not session then return end
    stopAnim(session.def)
    clearProp()
end)
