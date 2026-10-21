local Config <const> = require "config.config"

---@class FoodSlot
---@field name string
---@field slot integer
---@field count integer
---@field label string?
---@field metadata table

---@class MovePayload
---@field source number The player that moved the item
---@field action string 'move' | 'swap' | 'give' | 'stack'
---@field fromInventory any
---@field toInventory any
---@field items FoodSlot[] Food items taking part in the move

---@class ItemHandlers
---@field create fun(name: string, metadata: table): table Returns the metadata of a newly created item.
---@field move fun(payload: MovePayload): boolean Returns false to block the move.
---@field use fun(source: number, slot: { name: string, slot: integer }) Called when a food item is used.

local SUPPORTED <const> = { "ox_inventory", "ps-inventory", "jpr-inventory", "qb-inventory" }

--- Resolves the active inventory from Config.Inventory, auto detecting it when set to "auto".
---@return string? name The inventory resource, or nil when none is supported.
local function detect()
    for _, name in ipairs(SUPPORTED) do
        if Config.Inventory == name then return name end

        if Config.Inventory == "auto" then
            local state = GetResourceState(name)
            if state == "started" or state == "starting" then return name end
        end
    end
end

Modules.Server.Inventory.Name = detect()

if not Modules.Server.Inventory.Name then
    error(("[hype-consumables] No supported inventory found (Config.Inventory = %s). Supported: %s"):format(Config.Inventory, table.concat(SUPPORTED, ", ")))
end

Debug("info", "Inventory detected: %s", Modules.Server.Inventory.Name)
