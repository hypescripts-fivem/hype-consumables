---@diagnostic disable: duplicate-set-field
if Modules.Server.Inventory.Name ~= "ox_inventory" then return end

local ox <const> = exports.ox_inventory

local hookIds = {}

---@type { names: string[], handlers: ItemHandlers }?
local registered = nil

--- Normalises an ox_inventory slot into a FoodSlot.
---@param item any The ox_inventory slot data.
---@return FoodSlot? slot
local function wrap(item)
    if type(item) ~= "table" or not item.name then return nil end
    return { name = item.name, slot = item.slot, count = item.count or 1, label = item.label, metadata = item.metadata or {} }
end

--- (Re)registers the createItem and swapItems hooks for the registered food items.
---@return nil
local function register()
    if not registered then return end

    for i = 1, #hookIds do ox:removeHooks(hookIds[i]) end
    hookIds = {}

    local filter = {}
    for _, name in ipairs(registered.names) do filter[name] = true end

    hookIds[#hookIds + 1] = ox:registerHook("createItem", function(payload)
        local name = type(payload.item) == "table" and payload.item.name or payload.item
        return registered.handlers.create(name, payload.metadata or {})
    end, { itemFilter = filter })

    hookIds[#hookIds + 1] = ox:registerHook("swapItems", function(payload)
        local items = {}

        for _, key in ipairs({ "fromSlot", "toSlot" }) do
            local slot = payload[key]
            if type(slot) == "table" and filter[slot.name] then items[#items + 1] = wrap(slot) end
        end

        if #items == 0 then return true end

        return registered.handlers.move({
            source = payload.source,
            action = payload.action,
            fromInventory = payload.fromInventory,
            toInventory = payload.toInventory,
            items = items,
        })
    end, { itemFilter = filter })
end

--- Returns the item in a player's slot.
---@param source number The player's server id.
---@param slot integer The inventory slot.
---@return FoodSlot? slot
function Modules.Server.Inventory.GetSlot(source, slot)
    if type(slot) ~= "number" then return nil end
    return wrap(ox:GetSlot(source, slot))
end

--- Returns the first item of a player that matches the name and metadata.
---@param source number The player's server id.
---@param name string The item name.
---@param metadata table Metadata fields that must match.
---@return FoodSlot? slot
function Modules.Server.Inventory.FindByMetadata(source, name, metadata)
    return wrap(ox:GetSlotWithItem(source, name, metadata, false))
end

--- Returns every item a player carries.
---@param source number The player's server id.
---@return FoodSlot[] items
function Modules.Server.Inventory.GetItems(source)
    local result = {}
    for _, item in pairs(ox:GetInventoryItems(source) or {}) do
        local slot = wrap(item)
        if slot then result[#result + 1] = slot end
    end
    return result
end

--- Writes the metadata of a player's slot.
---@param source number The player's server id.
---@param slot integer The inventory slot.
---@param metadata table The metadata to store.
---@return nil
function Modules.Server.Inventory.SetMetadata(source, slot, metadata)
    ox:SetMetadata(source, slot, metadata)
end

--- Removes items from a specific slot.
---@param source number The player's server id.
---@param name string The item name.
---@param count integer The amount to remove.
---@param slot integer The inventory slot.
---@return boolean success
function Modules.Server.Inventory.RemoveFromSlot(source, name, count, slot)
    return ox:RemoveItem(source, name, count, nil, slot) == true
end

--- Adds items to a player.
---@param source number The player's server id.
---@param name string The item name.
---@param count integer The amount to add.
---@param metadata table? The metadata of the new items.
---@return boolean success
function Modules.Server.Inventory.AddItem(source, name, count, metadata)
    return ox:AddItem(source, name, count, metadata) == true
end

--- Checks whether a player has room for the items.
---@param source number The player's server id.
---@param name string The item name.
---@param count integer The amount to add.
---@param metadata table? The metadata of the new items.
---@return boolean canCarry
function Modules.Server.Inventory.CanCarry(source, name, count, metadata)
    return ox:CanCarryItem(source, name, count, metadata) == true
end

--- Checks whether an item is registered in the inventory.
---@param name string The item name.
---@return boolean exists
function Modules.Server.Inventory.ItemExists(name)
    return ox:Items(name) ~= nil
end

--- Returns the inventory label of an item.
---@param name string The item name.
---@return string? label
function Modules.Server.Inventory.ItemLabel(name)
    local item = ox:Items(name)
    return item and item.label
end

--- Registers the createItem and swapItems hooks of the food items. Item use goes through the
--- `client.export` of the item definitions (INSTALL/ox_inventory.lua), so handlers.use is not needed.
--- The hooks are restored when ox_inventory restarts.
---@param names string[] The food item names.
---@param handlers ItemHandlers
---@return nil
function Modules.Server.Inventory.RegisterItems(names, handlers)
    registered = { names = names, handlers = handlers }
    register()
end

AddEventHandler("onResourceStart", function(resource)
    if resource ~= "ox_inventory" then return end
    SetTimeout(1000, register)
end)
