local Config <const> = require "config.config"

Framework = {
    Name = nil,
    Server = {},
    Client = {},
}

local resources <const> = {
    qbx = "qbx_core",
    qb = "qb-core",
    esx = "es_extended",
    standalone = "standalone",
}

local candidates <const> = { "qbx_core", "qb-core", "es_extended" }

--- Resolves the active framework from Config.Framework, auto detecting it when set to "auto".
---@return "qbx_core"|"qb-core"|"es_extended"|"standalone" name
local function detect()
    if resources[Config.Framework] then return resources[Config.Framework] end

    for _, resource in ipairs(candidates) do
        local state = GetResourceState(resource)
        if state == "started" or state == "starting" then return resource end
    end

    return "standalone"
end

Framework.Name = detect()

Debug("info", "Framework detected: %s", Framework.Name)
