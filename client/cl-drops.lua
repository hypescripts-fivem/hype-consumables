local Config <const> = require "config.config"

local Drops <const> = Config.Drops

---@class ClientDrop
---@field id string
---@field name string
---@field coords vector3
---@field heading number
---@field point table lib.points
---@field entity integer?

---@type table<string, ClientDrop>
local drops = {}

--- Runs an ox_lib request without letting an invalid / missing asset error out.
---@param fn function lib.requestModel / lib.requestAnimDict
---@param asset string|number The asset to request.
---@return any? result The loaded asset, or nil when it failed.
local function request(fn, asset)
    local ok, result = pcall(fn, asset, 5000)
    return ok and result or nil
end

--- Plays an animation and waits until it is done.
---@param dict string
---@param clip string
---@param duration integer ms
---@return nil
local function playAnim(dict, clip, duration)
    if not request(lib.requestAnimDict, dict) then return end
    TaskPlayAnim(cache.ped, dict, clip, 4.0, 4.0, duration, 48, 0.0, false, false, false)
    RemoveAnimDict(dict)
    Wait(duration)
end

--- Returns the ground prop of a food, falling back to Config.Drops.fallbackProp.
---@param name string The item name.
---@return string model
local function resolveModel(name)
    local def = GetFoodDef(name)
    local model = def and def.dropProp

    if model and IsModelInCdimage(joaat(model)) then return model end
    return Drops.fallbackProp
end

--- Shows the summary of a drop.
---@param id string The drop id.
---@return nil
local function inspect(id)
    local ok, result = lib.callback.await("hype-consumables:server:inspectDrop", false, id)
    if not ok then return Notify("error." .. tostring(result), "error") end

    SendNUIMessage({ action = "nui/inspect", payload = { food = result } })
end

--- Picks a drop up.
---@param id string The drop id.
---@return nil
local function pickup(id)
    playAnim("pickup_object", "pickup_low", 900)

    local ok, result = lib.callback.await("hype-consumables:server:pickupDrop", false, id)
    if not ok then return Notify("error." .. tostring(result), "error") end

    Notify("notify.picked_up", "success")
end

--- Spawns the local prop and target options of a drop.
---@param drop ClientDrop
---@return nil
local function spawn(drop)
    if drop.entity then return end

    local model = request(lib.requestModel, resolveModel(drop.name))
    if not model or not drops[drop.id] or drop.entity then return end

    local entity = CreateObjectNoOffset(model, drop.coords.x, drop.coords.y, drop.coords.z, false, false, false)
    SetEntityHeading(entity, drop.heading)
    PlaceObjectOnGroundProperly(entity)
    FreezeEntityPosition(entity, true)
    SetModelAsNoLongerNeeded(model)

    drop.entity = entity

    if not Modules.Client.Target.AddLocalEntity then return end

    Modules.Client.Target.AddLocalEntity(entity, {
        {
            name = "hype_consumables:inspect",
            icon = "fa-solid fa-magnifying-glass",
            label = locale("target.inspect"),
            distance = Drops.interactDistance,
            onSelect = function() inspect(drop.id) end,
        },
        {
            name = "hype_consumables:pickup",
            icon = "fa-solid fa-hand",
            label = locale("target.pickup"),
            distance = Drops.interactDistance,
            onSelect = function() pickup(drop.id) end,
        },
    })
end

--- Deletes the local prop of a drop.
---@param drop ClientDrop
---@return nil
local function despawn(drop)
    if not drop.entity then return end

    if DoesEntityExist(drop.entity) then
        if Modules.Client.Target.RemoveLocalEntity then Modules.Client.Target.RemoveLocalEntity(drop.entity) end
        DeleteEntity(drop.entity)
    end

    drop.entity = nil
end

--- Registers a drop and spawns it while the player is nearby.
---@param data { id: string, name: string, coords: vector3, heading: number? }
---@return nil
local function add(data)
    if drops[data.id] then return end

    local drop = {
        id = data.id,
        name = data.name,
        coords = vec3(data.coords.x, data.coords.y, data.coords.z),
        heading = data.heading or 0.0,
    }

    drop.point = lib.points.new({
        coords = drop.coords,
        distance = Drops.renderDistance,
        onEnter = function() spawn(drop) end,
        onExit = function() despawn(drop) end,
    })

    drops[drop.id] = drop
end

--- Unregisters a drop and deletes its prop.
---@param id string The drop id.
---@return nil
local function remove(id)
    local drop = drops[id]
    if not drop then return end

    drops[id] = nil
    drop.point:remove()
    despawn(drop)
end

--- Puts the held / inventory food on the ground in front of the player.
---@param slot integer|"session" The inventory slot, or "session" for the food being eaten.
---@return nil
function PlaceFood(slot)
    if not Drops.enabled then return end
    if cache.vehicle then return Notify("error.in_vehicle", "error") end

    local ped = cache.ped
    local front = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.55, 0.0)
    local found, groundZ = GetGroundZFor_3dCoord(front.x, front.y, front.z + 1.0, false)
    local position = vec3(front.x, front.y, found and groundZ or (front.z - 0.95))

    playAnim("pickup_object", "putdown_low", 900)

    local ok, result = lib.callback.await("hype-consumables:server:placeDrop", false, slot, position, GetEntityHeading(ped))
    if not ok then return Notify("error." .. tostring(result), "error") end

    Notify("notify.dropped", "inform")
end

--- Reloads every drop from the server.
---@return nil
function LoadFoodDrops()
    if not Drops.enabled then return end

    for id in pairs(drops) do remove(id) end

    local list = lib.callback.await("hype-consumables:server:getDrops", false) or {}
    for _, data in ipairs(list) do add(data) end
end

RegisterNetEvent("hype-consumables:client:dropAdded", add)
RegisterNetEvent("hype-consumables:client:dropRemoved", remove)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= cache.resource then return end
    for _, drop in pairs(drops) do despawn(drop) end
end)
