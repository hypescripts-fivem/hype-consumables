---@diagnostic disable: duplicate-set-field
local inventory <const> = Modules.Server.Inventory.Name
if inventory ~= "qb-inventory" and inventory ~= "ps-inventory" and inventory ~= "jpr-inventory" then return end

if GetResourceState("qb-core") == "missing" then
    error(("[hype-consumables] %s needs qb-core"):format(inventory))
end

local QBCore <const> = exports["qb-core"]:GetCoreObject()

--- Normalises a qb style inventory slot into a FoodSlot. The metadata is copied, so changes are
--- only stored through SetMetadata.
---@param item any The qb item data.
---@return FoodSlot? slot
local function wrap(item)
    if type(item) ~= "table" or not item.name then return nil end
    return { name = item.name, slot = item.slot, count = item.amount or item.count or 1, label = item.label, metadata = table.clone(item.info or {}) }
end

--- Returns the inventory table of a player.
---@param source number The player's server id.
---@return table? items
local function items(source)
    local Player = QBCore.Functions.GetPlayer(source)
    return Player and Player.PlayerData.items
end

--- Returns the item in a player's slot.
---@param source number The player's server id.
---@param slot integer The inventory slot.
---@return FoodSlot? slot
function Modules.Server.Inventory.GetSlot(source, slot)
    if type(slot) ~= "number" then return nil end
    local list = items(source)
    return list and wrap(list[slot])
end

--- Returns the first item of a player that matches the name and metadata.
---@param source number The player's server id.
---@param name string The item name.
---@param metadata table Metadata fields that must match.
---@return FoodSlot? slot
function Modules.Server.Inventory.FindByMetadata(source, name, metadata)
    for _, item in pairs(items(source) or {}) do
        if item.name == name then
            local info = item.info or {}
            local matches = true

            for key, value in pairs(metadata) do
                if info[key] ~= value then matches = false break end
            end

            if matches then return wrap(item) end
        end
    end
end

--- Returns every item a player carries.
---@param source number The player's server id.
---@return FoodSlot[] items
function Modules.Server.Inventory.GetItems(source)
    local result = {}
    for _, item in pairs(items(source) or {}) do
        local slot = wrap(item)
        if slot then result[#result + 1] = slot end
    end
    return result
end

--- Writes the metadata (`info`) of a player's slot.
---@param source number The player's server id.
---@param slot integer The inventory slot.
---@param metadata table The metadata to store.
---@return nil
function Modules.Server.Inventory.SetMetadata(source, slot, metadata)
    local Player = QBCore.Functions.GetPlayer(source)
    local list = Player and Player.PlayerData.items
    if not list or not list[slot] then return end

    list[slot].info = metadata
    Player.Functions.SetPlayerData("items", list)
end

--- Removes items from a specific slot.
---@param source number The player's server id.
---@param name string The item name.
---@param count integer The amount to remove.
---@param slot integer The inventory slot.
---@return boolean success
function Modules.Server.Inventory.RemoveFromSlot(source, name, count, slot)
    return exports[inventory]:RemoveItem(source, name, count, slot, "hype-consumables") == true
end

--- Adds items to a player.
---@param source number The player's server id.
---@param name string The item name.
---@param count integer The amount to add.
---@param metadata table? The metadata (`info`) of the new items.
---@return boolean success
function Modules.Server.Inventory.AddItem(source, name, count, metadata)
    return exports[inventory]:AddItem(source, name, count, false, metadata, "hype-consumables") == true
end

--- Checks whether a player has room for the items.
---@param source number The player's server id.
---@param name string The item name.
---@param count integer The amount to add.
---@return boolean canCarry
function Modules.Server.Inventory.CanCarry(source, name, count)
    return exports[inventory]:CanAddItem(source, name, count) == true
end

--- Checks whether an item is registered in the qb-core shared items.
---@param name string The item name.
---@return boolean exists
function Modules.Server.Inventory.ItemExists(name)
    return QBCore.Shared.Items[name] ~= nil
end

--- Returns the qb-core shared label of an item.
---@param name string The item name.
---@return string? label
function Modules.Server.Inventory.ItemLabel(name)
    local item = QBCore.Shared.Items[name]
    return item and item.label
end

--- Registers the food items as usable items. qb style inventories have no item hooks, so
--- metadata is created on first use and moves are validated when the item is used again.
---@param names string[] The food item names.
---@param handlers ItemHandlers
---@return nil
function Modules.Server.Inventory.RegisterItems(names, handlers)
    for _, name in ipairs(names) do
        QBCore.Functions.CreateUseableItem(name, function(source, item)
            handlers.use(source, { name = item.name, slot = item.slot })
        end)
    end
end
