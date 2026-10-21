local Config <const> = require "config.config"

local PROVIDERS <const> = { "okokNotify", "ps-ui", "ox_lib" }

local TYPES <const> = {
    okokNotify = { inform = "info" },
    ["ps-ui"] = { inform = "primary" },
}

--- Returns the notification resource to use, honouring Config.Notifications. Falls back to ox_lib,
--- which is always running as a dependency.
---@return string resource
local function provider()
    if Config.Notifications ~= "auto" then return Config.Notifications end

    for _, name in ipairs(PROVIDERS) do
        if GetResourceState(name) == "started" then return name end
    end

    return "ox_lib"
end

--- Sends a UI notification to the local player using the configured notification resource.
--- Supports: okokNotify, ps-ui, ox_lib.
---@param title string The notification title displayed in the header.
---@param message string The notification body text.
---@param time number|nil Duration in milliseconds the notification stays visible. Defaults to 5000.
---@param type string|nil "success" | "error" | "inform" | "warning". Defaults to "inform".
---@return nil
function Modules.Client.Notify.SendNotify(title, message, time, type)
    local resource = provider()
    time = time or 5000
    type = type or "inform"
    type = TYPES[resource] and TYPES[resource][type] or type

    if resource == "okokNotify" then
        exports["okokNotify"]:Alert(title, message, time, type)
    elseif resource == "ps-ui" then
        exports["ps-ui"]:Notify(message, type, time)
    else
        lib.notify({ title = title, description = message, type = type, duration = time })
    end
end
