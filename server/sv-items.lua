local Config <const> = require "config.config"

local counter = 0

--- Returns a server wide unique id.
---@return string id
function NewFoodId()
    counter = (counter + 1) % 0xFFFF
    return ("%x%04x%04x"):format(os.time(), counter, math.random(0, 0xFFFF))
end

--- Checks whether the food has passed its expiry time.
---@param metadata table The item metadata.
---@param now integer? os.time() value, defaults to now.
---@return boolean spoiled
function IsFoodSpoiled(metadata, now)
    return metadata.isPerishable == true
        and type(metadata.expiresAt) == "number"
        and (now or os.time()) >= metadata.expiresAt
end

--- Checks whether the metadata has already been prepared by this resource.
---@param metadata any The item metadata.
---@return boolean prepared
function IsFoodPrepared(metadata)
    return type(metadata) == "table"
        and type(metadata.createdAt) == "number"
        and type(metadata.amount) == "number"
        and type(metadata.initialAmount) == "number"
end

--- Formats an amount with its unit.
---@param def FoodDef
---@param amount number
---@return string text
local function formatAmount(def, amount)
    if def.single then return locale("unit.portion") end
    return ("%d %s"):format(math.floor(amount + 0.5), locale("unit." .. def.unit))
end

--- Rebuilds the visible fields (weight, durability, description, label) from the metadata.
---@param def FoodDef
---@param metadata table The item metadata, updated in place.
---@param now integer? os.time() value, defaults to now.
---@return table metadata
function DecorateFood(def, metadata, now)
    now = now or os.time()

    local amount = math.max(0, metadata.amount)
    local spoiled = IsFoodSpoiled(metadata, now)

    metadata.spoiled = spoiled or nil

    if def.single then
        metadata.weight = nil
        metadata.durability = nil
    else
        metadata.weight = math.floor(amount + 0.5)
        metadata.durability = math.max(1, math.floor(amount / metadata.initialAmount * 100 + 0.5))
    end

    local lines = {}

    if not def.single then
        lines[#lines + 1] = locale("item.amount", formatAmount(def, amount), formatAmount(def, metadata.initialAmount))
    end

    if spoiled then
        lines[#lines + 1] = locale("item.spoiled")
    elseif metadata.isPerishable and metadata.expiresAt then
        lines[#lines + 1] = locale("item.expires", os.date("%d.%m.%Y %H:%M", metadata.expiresAt))
    else
        lines[#lines + 1] = locale("item.non_perishable")
    end

    metadata.description = table.concat(lines, "  \n")
    metadata.label = spoiled and Config.Spoilage.labelSuffix and locale("item.spoiled_label", Modules.Server.Inventory.ItemLabel(def.name) or def.label) or nil

    return metadata
end

--- Writes the starting values of a newly created item. Metadata that is already prepared is kept,
--- so transfers, drops and pickups never reset the expiry time.
---@param name string The item name.
---@param metadata table? The item metadata.
---@return table metadata
function PrepareFood(name, metadata)
    local def = GetFoodDef(name)
    metadata = type(metadata) == "table" and metadata or {}
    if not def then return metadata end

    if IsFoodPrepared(metadata) then
        return DecorateFood(def, metadata)
    end

    local now = os.time()

    metadata.amount = def.total
    metadata.initialAmount = def.total
    metadata.createdAt = now
    metadata.isPerishable = def.perishable
    metadata.foodCategory = def.category
    metadata.expiresAt = def.perishable and (now + def.spoilTime) or nil
    metadata.foodId = nil

    return DecorateFood(def, metadata, now)
end

--- Returns the key used for locks and sessions. Sealed packages have no id, so inventory + slot is used.
---@param inventoryId any The inventory the item is in.
---@param slot FoodSlot
---@return string key
function GetFoodKey(inventoryId, slot)
    return slot.metadata.foodId or ("%s:%s"):format(inventoryId, slot.slot)
end

--- Reads the food in a player's slot and prepares its metadata when it is missing (items from before this resource).
---@param source number The player's server id.
---@param slotId integer The inventory slot.
---@return FoodSlot? slot
---@return FoodDef? def
function ReadFood(source, slotId)
    local slot = Modules.Server.Inventory.GetSlot(source, slotId)
    if not slot then return nil end

    local def = GetFoodDef(slot.name)
    if not def then return nil end

    if not IsFoodPrepared(slot.metadata) then
        slot.metadata = PrepareFood(slot.name, slot.metadata)
        Modules.Server.Inventory.SetMetadata(source, slot.slot, slot.metadata)
    end

    return slot, def
end

--- Finds an opened food item by its id.
---@param source number The player's server id.
---@param name string The item name.
---@param foodId string The food id.
---@return FoodSlot? slot
---@return FoodDef? def
function FindFood(source, name, foodId)
    local def = GetFoodDef(name)
    if not def or type(foodId) ~= "string" then return nil end

    local slot = Modules.Server.Inventory.FindByMetadata(source, name, { foodId = foodId })
    if not slot or slot.metadata.foodId ~= foodId then return nil end

    return slot, def
end

--- Returns the summary sent to the NUI (display only).
---@param def FoodDef
---@param metadata table The item metadata.
---@return table summary
function GetFoodSummary(def, metadata)
    return {
        name = def.name,
        label = Modules.Server.Inventory.ItemLabel(def.name) or def.label,
        unit = def.unit,
        single = def.single,
        amount = metadata.amount,
        initialAmount = metadata.initialAmount,
        biteSize = def.biteSize,
        bitesLeft = GetBitesLeft(def, metadata.amount),
        totalBites = def.bites,
        perishable = metadata.isPerishable == true,
        expiresAt = metadata.expiresAt,
        spoiled = IsFoodSpoiled(metadata),
        category = metadata.foodCategory or def.category,
        now = os.time(),
    }
end
