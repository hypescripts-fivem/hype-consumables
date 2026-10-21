local Config <const> = require "config.config"

--- Marks a spoiled item, or turns it into its spoiled item when one is configured.
--- Items in a pending transfer are skipped and checked again on the next round.
---@param source number The player's server id.
---@param slot FoodSlot
---@param def FoodDef
---@return boolean? changed True when the item was updated.
local function spoil(source, slot, def)
    if IsFoodLocked(GetFoodKey(source, slot)) then return end

    local target = def.spoiledItem

    if target and Modules.Server.Inventory.ItemExists(target) then
        if not Modules.Server.Inventory.RemoveFromSlot(source, slot.name, slot.count, slot.slot) then return end

        if not Modules.Server.Inventory.AddItem(source, target, slot.count) then
            Modules.Server.Inventory.AddItem(source, slot.name, slot.count, DecorateFood(def, slot.metadata))
        end

        return true
    end

    Modules.Server.Inventory.SetMetadata(source, slot.slot, DecorateFood(def, slot.metadata))
    return true
end

--- Prepares the food a player carries and marks the items that have spoiled.
---@param source number The player's server id.
---@return integer changed Number of updated items.
function CheckPlayerFood(source)
    local now = os.time()
    local changed = 0

    for _, slot in ipairs(Modules.Server.Inventory.GetItems(source)) do
        local def = GetFoodDef(slot.name)

        if def then
            if not IsFoodPrepared(slot.metadata) then
                Modules.Server.Inventory.SetMetadata(source, slot.slot, PrepareFood(slot.name, slot.metadata))
                changed += 1
            elseif IsFoodSpoiled(slot.metadata, now)
                and (not slot.metadata.spoiled or (def.spoiledItem and Modules.Server.Inventory.ItemExists(def.spoiledItem))) then
                if spoil(source, slot, def) then
                    changed += 1
                    NotifyPlayer(source, "notify.spoiled_in_inventory", "warning", Modules.Server.Inventory.ItemLabel(def.name) or def.label)
                end
            end
        end
    end

    return changed
end

CreateThread(function()
    while true do
        Wait(Config.Spoilage.checkInterval * 1000)

        for _, id in ipairs(GetPlayers()) do
            local source = tonumber(id) --[[@as number]]
            local ok, err = pcall(CheckPlayerFood, source)
            if not ok then Debug("error", "Spoilage check failed (%s): %s", source, err) end
            Wait(50)
        end
    end
end)
