local Config <const> = require "config.config"
local Foods <const> = require "config.foods"

SettingsSections = { "foods", "categories", "general" }

GeneralRules = {
    consume = {
        table = "Consume",
        fields = {
            biteTime = { "number", 250, 60000, true },
            biteOnStart = { "boolean" },
            minBiteRatio = { "number", 0, 1 },
            allowInVehicle = { "boolean" },
            allowSprint = { "boolean" },
            cancelOnRagdoll = { "boolean" },
        },
    },
    spoilage = {
        table = "Spoilage",
        fields = {
            checkInterval = { "number", 30, 86400, true },
            allowConsume = { "boolean" },
            nutritionMultiplier = { "number", 0, 5 },
            healthLossPerBite = { "number", 0, 100, true },
            spoiledItem = { "item" },
            labelSuffix = { "boolean" },
        },
    },
    transfer = {
        table = "Transfer",
        fields = {
            distance = { "number", 0.5, 50 },
            timeout = { "number", 5, 300, true },
            cooldown = { "number", 0, 300, true },
            showNames = { "boolean" },
        },
    },
    drops = {
        table = "Drops",
        fields = {
            maxTotal = { "number", 0, 10000, true },
            maxPerPlayer = { "number", 0, 100, true },
            lifetime = { "number", 0, 30 * 24 * 60 * 60, true },
            removeSpoiled = { "boolean" },
        },
    },
    needs = {
        table = "Needs",
        fields = { enabled = { "boolean" } },
    },
}

-- Fields of one low hunger / thirst stage ("text" = an effect name, "" allowed)
local NEED_STAGE_FIELDS <const> = {
    below = { "number", 0, 100 },
    screen = { "text" },
    timecycle = { "text" },
    timecycleStrength = { "number", 0, 1 },
    walk = { "text" },
    shake = { "text" },
    shakeAmplitude = { "number", 0, 5 },
    fallMin = { "number", 0, 3600, true },
    fallMax = { "number", 0, 3600, true },
}

for _, need in ipairs({ "hunger", "thirst" }) do
    GeneralRules[need] = { table = { "Needs", need }, fields = { enabled = { "boolean" } } }
    for _, stage in ipairs({ "mild", "severe" }) do
        GeneralRules[need .. stage:sub(1, 1):upper() .. stage:sub(2)] = { table = { "Needs", need, stage }, fields = NEED_STAGE_FIELDS }
    end
end

--- Resolves the config table a GeneralRules group writes to (a Config key or a path of keys).
---@param path string|string[]
---@return table
local function ruleTable(path)
    if type(path) == "string" then return Config[path] end

    local target = Config
    for _, key in ipairs(path) do target = target[key] end
    return target
end

function PlainCopy(value)
    local kind = type(value)
    if kind == "vector3" then return { x = value.x, y = value.y, z = value.z } end
    if kind ~= "table" then return value end

    local copy = {}
    for key, entry in pairs(value) do copy[key] = PlainCopy(entry) end
    return copy
end

local function currentGeneral()
    local general = {}
    for group, rules in pairs(GeneralRules) do
        local source = ruleTable(rules.table)
        general[group] = {}
        for field in pairs(rules.fields) do general[group][field] = source[field] end
    end
    return general
end

local defaults <const> = {
    foods = PlainCopy(Foods),
    categories = PlainCopy(Config.Categories),
    general = currentGeneral(),
}

function GetCurrentSettings(section)
    if section == "foods" then return PlainCopy(GetRawFoods()) end
    if section == "categories" then return PlainCopy(Config.Categories) end
    return currentGeneral()
end

function GetDefaultSettings(section)
    return PlainCopy(defaults[section])
end

function IsSettingsSection(section)
    return defaults[section] ~= nil
end

function ApplySettings(settings)
    local general = settings.general or defaults.general

    for group, rules in pairs(GeneralRules) do
        local target = ruleTable(rules.table)
        local values = general[group] or defaults.general[group]
        for field in pairs(rules.fields) do
            local value = values[field]
            if value == nil then value = defaults.general[group][field] end
            target[field] = value
        end
    end

    local categories = settings.categories or defaults.categories
    for key in pairs(Config.Categories) do Config.Categories[key] = nil end
    for key, value in pairs(categories) do Config.Categories[key] = PlainCopy(value) end

    SetFoodDefinitions(PlainCopy(settings.foods or defaults.foods))
end
