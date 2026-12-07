local Config <const> = require "config.config"

local Drops <const> = Config.Drops

---@class FoodDrop
---@field id string
---@field name string
---@field metadata table
---@field coords vector3
---@field heading number
---@field owner string?
---@field createdAt integer
---@field claimed number? Player currently picking the drop up

---@type table<string, FoodDrop>
local drops = {}
local total = 0

function GetFoodDropCount()
    return total
end

--- Returns the lightweight record sent to clients.
---@param drop FoodDrop
---@return table record
local function public(drop)
    return { id = drop.id, name = drop.name, coords = drop.coords, heading = drop.heading }
end

--- Stores a drop in memory.
---@param drop FoodDrop
---@return nil
local function add(drop)
    drops[drop.id] = drop
    total += 1
end

--- Removes a drop from memory, the database and every client.
---@param id string The drop id.
---@param reason string Reason written to the debug log.
---@return nil
local function remove(id, reason)
    local drop = drops[id]
    if not drop then return end

    drops[id] = nil
    total -= 1

    if Drops.persist then
        MySQL.prepare("DELETE FROM `hype_consumables_drops` WHERE `id` = ?", { id })
    end

    TriggerClientEvent("hype-consumables:client:dropRemoved", -1, id)
    Debug("info", "Drop removed %s (%s)", id, reason)
end

--- Counts the drops placed by a player.
---@param owner string The player's identifier.
---@return integer count
local function countOwned(owner)
    local count = 0
    for _, drop in pairs(drops) do
        if drop.owner == owner then count += 1 end
    end
    return count
end

--- Checks whether a player is close enough to interact with a drop.
---@param source number The player's server id.
---@param drop FoodDrop
---@return boolean inRange
local function inRange(source, drop)
    local origin = GetPlayerCoords(source)
    return origin and #(origin - drop.coords) <= Drops.interactDistance + 2.0 or false
end

--- Creates the drops table and restores the persisted drops.
---@return nil
function InitDrops()
    if not Drops.enabled then return end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hype_consumables_drops` (
            `id` VARCHAR(32) NOT NULL,
            `item` VARCHAR(64) NOT NULL,
            `metadata` LONGTEXT NOT NULL,
            `x` FLOAT NOT NULL,
            `y` FLOAT NOT NULL,
            `z` FLOAT NOT NULL,
            `heading` FLOAT NOT NULL DEFAULT 0,
            `owner` VARCHAR(64) NULL DEFAULT NULL,
            `created_at` INT NOT NULL,
            PRIMARY KEY (`id`)
        )
    ]])

    if not Drops.persist then
        MySQL.query.await("DELETE FROM `hype_consumables_drops`")
        return
    end

    local rows = MySQL.query.await("SELECT * FROM `hype_consumables_drops`") or {}
    local skipped = 0

    for _, row in ipairs(rows) do
        local metadata = json.decode(row.metadata)

        if GetFoodDef(row.item) and Modules.Server.Inventory.ItemExists(row.item) and IsFoodPrepared(metadata) then
            add({
                id = row.id,
                name = row.item,
                metadata = metadata,
                coords = vec3(row.x, row.y, row.z),
                heading = row.heading,
                owner = row.owner,
                createdAt = row.created_at,
            })
        else
            skipped += 1
        end
    end

    print(("[hype-consumables] Loaded %s food drops%s"):format(total, skipped > 0 and (", skipped %s unknown records"):format(skipped) or ""))
end

--- Removes expired (and, when configured, spoiled) drops. Drops being picked up are left alone.
---@return nil
function CleanupDrops()
    local now = os.time()

    for id, drop in pairs(drops) do
        if not drop.claimed then
            if Drops.lifetime > 0 and now - drop.createdAt >= Drops.lifetime then
                remove(id, "expired")
            elseif Drops.removeSpoiled and IsFoodSpoiled(drop.metadata, now) then
                remove(id, "spoiled")
            end
        end
    end
end

lib.callback.register("hype-consumables:server:getDrops", function()
    local list = {}
    for _, drop in pairs(drops) do list[#list + 1] = public(drop) end
    return list
end)

lib.callback.register("hype-consumables:server:placeDrop", function(source, slotId, coords, heading)
    if not Drops.enabled then return false, "disabled" end
    if not Throttle(source, "drop", 1000) then return false, "cooldown" end

    if total >= Drops.maxTotal then return false, "drop_limit" end

    local owner = Framework.Server.GetPlayerIdentifier(source)
    if Drops.maxPerPlayer > 0 and owner and countOwned(owner) >= Drops.maxPerPlayer then
        return false, "drop_player_limit"
    end

    local slot, def = ReadFood(source, ResolveFoodSlot(source, slotId))
    if not slot or not def then return false, "invalid" end

    local key = GetFoodKey(source, slot)
    if IsFoodLocked(key) then return false, "busy" end

    local origin = GetPlayerCoords(source)
    if not origin then return false, "invalid" end

    local position = origin - vec3(0.0, 0.0, 0.95)
    if type(coords) == "vector3" and #(coords - origin) <= Drops.placeDistance then
        position = coords
    end

    local metadata = slot.metadata

    if not Modules.Server.Inventory.RemoveFromSlot(source, slot.name, 1, slot.slot) then return false, "invalid" end

    if slot.count <= 1 or metadata.foodId then OnFoodMoved(key, false) end

    local drop = {
        id = NewFoodId(),
        name = slot.name,
        metadata = metadata,
        coords = position,
        heading = type(heading) == "number" and heading % 360 or 0.0,
        owner = owner,
        createdAt = os.time(),
    }

    add(drop)

    if Drops.persist then
        MySQL.prepare(
            "INSERT INTO `hype_consumables_drops` (`id`, `item`, `metadata`, `x`, `y`, `z`, `heading`, `owner`, `created_at`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
            { drop.id, drop.name, json.encode(metadata), position.x, position.y, position.z, drop.heading, owner, drop.createdAt }
        )
    end

    TriggerClientEvent("hype-consumables:client:dropAdded", -1, public(drop))
    Debug("success", "%s dropped %s (%s)", source, drop.name, drop.id)

    return true
end)

lib.callback.register("hype-consumables:server:inspectDrop", function(source, id)
    if not Throttle(source, "inspect") then return false, "cooldown" end

    local drop = drops[id]
    if not drop then return false, "drop_gone" end
    if not inRange(source, drop) then return false, "too_far" end

    local def = GetFoodDef(drop.name)
    if not def then return false, "invalid" end

    return true, GetFoodSummary(def, drop.metadata)
end)

lib.callback.register("hype-consumables:server:pickupDrop", function(source, id)
    if not Throttle(source, "pickup", 750) then return false, "cooldown" end

    local drop = drops[id]
    if not drop or drop.claimed then return false, "drop_gone" end
    if not inRange(source, drop) then return false, "too_far" end

    drop.claimed = source

    if not Modules.Server.Inventory.CanCarry(source, drop.name, 1, drop.metadata) or not Modules.Server.Inventory.AddItem(source, drop.name, 1, drop.metadata) then
        drop.claimed = nil
        return false, "no_space"
    end

    remove(id, ("picked up by %s"):format(source))
    return true
end)

CreateThread(function()
    while true do
        Wait(60 * 1000)
        if Drops.enabled then CleanupDrops() end
    end
end)
