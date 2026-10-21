local Config <const> = require "config.config"

local controlActions <const> = {
    bite = function() TakeBite() end,
    give = function() OpenFoodTransfer("session") end,
    drop = function() PlaceFood("session") end,
    stop = function() StopEating("notify.put_away", true) end,
}

local keybinds = {}

for name, onPressed in pairs({
    accept = function() AcceptFoodTransfer() end,
    decline = function() DeclineFoodTransfer() end,
}) do
    keybinds[name] = lib.addKeybind({
        name = "hype_consumables_" .. name,
        description = locale("keys." .. name),
        defaultKey = Config.Keys[name],
        disabled = true,
        onPressed = onPressed,
    })
end

--- Shows a localised notification through the notify module.
---@param key string The locale key.
---@param notifyType string? "success" | "error" | "inform" | "warning", defaults to "inform".
---@param args any[]? Locale arguments.
---@return nil
function Notify(key, notifyType, args)
    Modules.Client.Notify.SendNotify(locale("title"), locale(key, table.unpack(args or {})), nil, notifyType)
end

--- Returns which control actions are currently available.
---@return table<string, boolean> active
local function activeControls()
    local eating = IsEating()
    local picking = IsPickingTransfer()

    return {
        bite = eating and not picking,
        drop = eating and not picking,
        stop = eating and not picking,
        give = eating or picking,
    }
end

local controlLoop = false

--- Disables the food keys every frame while eating / picking a player and handles the presses.
--- A press runs once even when several controls of the same key fire in the same frame, in its
--- own thread because the action may wait for the server.
---@return nil
local function startControlLoop()
    if controlLoop then return end
    controlLoop = true

    CreateThread(function()
        while IsEating() or IsPickingTransfer() do
            local active = activeControls()
            local blocked = IsPauseMenuActive()

            for name, entry in pairs(Config.Controls) do
                if active[name] then
                    local pressed = false

                    for _, control in ipairs(entry.controls) do
                        DisableControlAction(0, control, true)
                        if not blocked and IsDisabledControlJustPressed(0, control) then pressed = true end
                    end

                    if pressed then CreateThread(controlActions[name]) end
                end
            end

            Wait(0)
        end

        controlLoop = false
    end)
end

--- Enables / disables the keys for the current state. While not eating, the food keys belong to
--- the game and other scripts.
---@return nil
function RefreshFoodKeys()
    local offerKeys = IsPickingTransfer() or HasFoodOffer()

    for _, keybind in pairs(keybinds) do
        keybind:disable(not offerKeys)
    end

    if IsEating() or IsPickingTransfer() then startControlLoop() end
end

--- Returns the key labels shown in the UI. Special keys may come back as a numeric code, in which
--- case the configured key is shown.
---@return table<string, string> keys
function GetFoodKeys()
    local keys = {}

    for name, entry in pairs(Config.Controls) do
        keys[name] = entry.label
    end

    for name, keybind in pairs(keybinds) do
        local key = keybind:getCurrentKey()
        if type(key) ~= "string" or key == "" or key:find("^%d+$") then key = Config.Keys[name] end
        keys[name] = key
    end

    return keys
end

--- ox_inventory item use: client = { export = 'hype-consumables.useFood' }
---@param _ table The ox_inventory item data.
---@param slot { name: string, slot: integer, metadata: table } The used slot.
---@return nil
exports("useFood", function(_, slot)
    UseFood(slot)
end)

RegisterNetEvent("hype-consumables:client:useFood", function(slot)
    UseFood(slot)
end)

--- ox_inventory item button: give to a nearby player.
---@param slot integer The inventory slot.
---@return nil
exports("giveFood", function(slot)
    if type(slot) ~= "number" then return end
    exports.ox_inventory:closeInventory()
    OpenFoodTransfer(slot)
end)

--- ox_inventory item button: put on the ground.
---@param slot integer The inventory slot.
---@return nil
exports("dropFood", function(slot)
    if type(slot) ~= "number" then return end
    exports.ox_inventory:closeInventory()
    PlaceFood(slot)
end)

RegisterNUICallback("nui/ready", function(_, cb)
    cb({ success = true, data = { locales = lib.getLocales(), keys = GetFoodKeys() } })
end)

RegisterNetEvent("hype-consumables:client:notify", function(key, notifyType, args)
    Notify(key, notifyType, args)
end)

--- Checks the inventory food on the server and loads the drops.
---@return nil
local function ready()
    TriggerServerEvent("hype-consumables:server:ready")
    LoadFoodDrops()
end

AddEventHandler("hype-consumables:client:player-loaded", ready)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(250) end
    ready()
end)
