local Config <const> = require "config.config"

local Admin <const> = Config.Admin
local ACE <const> = ("command.%s"):format(Admin.command)
local NAME_PATTERN <const> = "^[%w_%-]+$"
local EFFECT_PATTERN <const> = "^[%w_%-@%.]+$"
local MAX_SPOIL_TIME <const> = 365 * 24 * 60 * 60

local overrides = {}
local loaded = false

local function isName(value)
    return type(value) == "string" and #value > 0 and #value <= 64 and value:find(NAME_PATTERN) ~= nil
end

local function number(value, min, max, integer)
    value = tonumber(value)
    if not value or value ~= value or value < min or value > max then return nil end
    if integer then value = math.floor(value + 0.5) end
    return value
end

local function text(value, maxLength)
    if type(value) ~= "string" then return nil end
    value = value:match("^%s*(.-)%s*$")
    if value == "" or #value > maxLength then return nil end
    return value
end

local function vector(value, limit)
    if type(value) ~= "table" then return nil end
    local x, y, z = number(value.x, -limit, limit), number(value.y, -limit, limit), number(value.z, -limit, limit)
    if not x or not y or not z then return nil end
    return { x = x, y = y, z = z }
end

local FOOD_NUMBERS <const> = {
    biteTime = { 250, 60000, true },
    hungerPerBite = { 0, 100 },
    thirstPerBite = { 0, 100 },
    hungerPerUse = { 0, 100 },
    thirstPerUse = { 0, 100 },
    spoilTime = { 60, MAX_SPOIL_TIME, true },
}

local function validateFood(def, categories)
    if type(def) ~= "table" then return nil, "definition" end

    local clean = {}

    clean.label = text(def.label, 64)
    if not clean.label then return nil, "label" end

    if not isName(def.category) or not categories[def.category] then return nil, "category" end
    clean.category = def.category

    if def.unit ~= nil then
        if def.unit ~= "g" and def.unit ~= "ml" then return nil, "unit" end
        clean.unit = def.unit
    end

    if def.defaultWeight ~= nil then
        clean.defaultWeight = number(def.defaultWeight, 1, 100000, true)
        if not clean.defaultWeight then return nil, "defaultWeight" end

        if def.biteSize ~= nil then
            clean.biteSize = number(def.biteSize, 1, clean.defaultWeight)
            if not clean.biteSize then return nil, "biteSize" end
        elseif def.bites ~= nil then
            clean.bites = number(def.bites, 1, math.min(1000, clean.defaultWeight), true)
            if not clean.bites then return nil, "bites" end
        end
    end

    for field, range in pairs(FOOD_NUMBERS) do
        if def[field] ~= nil then
            clean[field] = number(def[field], range[1], range[2], range[3])
            if not clean[field] then return nil, field end
        end
    end

    if def.perishable ~= nil then
        if type(def.perishable) ~= "boolean" then return nil, "perishable" end
        clean.perishable = def.perishable
    end

    if def.spoiledItem ~= nil then
        if def.spoiledItem ~= false and not isName(def.spoiledItem) then return nil, "spoiledItem" end
        clean.spoiledItem = def.spoiledItem
    end

    if def.emptyItem ~= nil then
        if not isName(def.emptyItem) then return nil, "emptyItem" end
        clean.emptyItem = def.emptyItem
    end

    local anim = def.animation
    if anim ~= nil then
        if type(anim) ~= "table" then return nil, "animation" end

        local dict, clip = text(anim.dict, 128), text(anim.clip, 128)
        local flag = anim.flag == nil and 49 or number(anim.flag, 0, 1048576, true)
        if not dict or not clip or not flag then return nil, "animation" end

        clean.animation = { dict = dict, clip = clip, flag = flag }
    end

    local prop = def.prop
    if prop ~= nil then
        if type(prop) ~= "table" then return nil, "prop" end

        local model = text(prop.model, 64)
        local bone = number(prop.bone, 0, 100000, true)
        local pos, rot = vector(prop.pos, 10), vector(prop.rot, 720)
        if not model then return nil, "prop.model" end
        if not bone then return nil, "prop.bone" end
        if not pos then return nil, "prop.pos" end
        if not rot then return nil, "prop.rot" end

        clean.prop = { model = model, bone = bone, pos = pos, rot = rot }
    end

    if def.dropProp ~= nil then
        clean.dropProp = text(def.dropProp, 64)
        if not clean.dropProp then return nil, "dropProp" end
    end

    return clean
end

local function validateFoods(value, categories)
    if type(value) ~= "table" or table.type(value) == "array" then return nil, "foods" end

    local clean, count = {}, 0

    for name, def in pairs(value) do
        if not isName(name) then return nil, ("foods.%s"):format(tostring(name)) end

        local food, field = validateFood(def, categories)
        if not food then return nil, ("%s.%s"):format(name, field) end

        clean[name] = food
        count += 1
        if count > 500 then return nil, "foods (max 500)" end
    end

    return clean
end

local function validateCategories(value, foods)
    if type(value) ~= "table" or table.type(value) == "array" then return nil, "categories" end

    local clean, count = {}, 0

    for name, category in pairs(value) do
        if not isName(name) or type(category) ~= "table" then return nil, ("categories.%s"):format(tostring(name)) end
        if type(category.perishable) ~= "boolean" then return nil, ("%s.perishable"):format(name) end
        if category.unit ~= "g" and category.unit ~= "ml" then return nil, ("%s.unit"):format(name) end

        local entry = { perishable = category.perishable, unit = category.unit }

        if category.spoilTime ~= nil then
            entry.spoilTime = number(category.spoilTime, 60, MAX_SPOIL_TIME, true)
            if not entry.spoilTime then return nil, ("%s.spoilTime"):format(name) end
        end

        clean[name] = entry
        count += 1
        if count > 50 then return nil, "categories (max 50)" end
    end

    if count == 0 then return nil, "categories" end

    for foodName, food in pairs(foods) do
        if not clean[food.category] then return nil, ("%s -> %s"):format(foodName, tostring(food.category)) end
    end

    return clean
end

local function validateGeneral(value)
    if type(value) ~= "table" then return nil, "general" end

    local clean = {}
    local defaults = GetDefaultSettings("general")

    for group, rules in pairs(GeneralRules) do
        -- Groups / fields added in a later version are missing from older saves: those fall back to the config
        local values = value[group]
        if values == nil then values = defaults[group] end
        if type(values) ~= "table" then return nil, group end

        clean[group] = {}

        for field, rule in pairs(rules.fields) do
            local entry, result = values[field], nil
            if entry == nil then entry = defaults[group][field] end

            if rule[1] == "boolean" then
                if type(entry) == "boolean" then result = entry end
            elseif rule[1] == "item" then
                if entry == false or isName(entry) then result = entry end
            elseif rule[1] == "text" then
                if entry == "" or (type(entry) == "string" and #entry <= 64 and entry:find(EFFECT_PATTERN)) then result = entry end
            else
                result = number(entry, rule[2], rule[3], rule[4])
            end

            if result == nil then return nil, ("%s.%s"):format(group, field) end
            clean[group][field] = result
        end
    end

    return clean
end

local function validate(section, value)
    if section == "foods" then return validateFoods(value, Config.Categories) end
    if section == "categories" then return validateCategories(value, GetRawFoods()) end
    return validateGeneral(value)
end

function LoadConsumableSettings()
    local ok, rows = pcall(function()
        MySQL.query.await([[
            CREATE TABLE IF NOT EXISTS `hype_consumables_settings` (
                `key` VARCHAR(32) NOT NULL,
                `value` LONGTEXT NOT NULL,
                PRIMARY KEY (`key`)
            )
        ]])
        return MySQL.query.await("SELECT `key`, `value` FROM `hype_consumables_settings`")
    end)

    if not ok then
        print(("^1[hype-consumables] Could not load the admin panel settings: %s^0"):format(tostring(rows)))
        rows = nil
    end

    local saved = {}
    for _, row in ipairs(rows or {}) do
        local decoded, value = pcall(json.decode, row.value)
        if decoded and IsSettingsSection(row.key) then saved[row.key] = value end
    end

    local function accept(section, clean, field)
        if clean then
            overrides[section] = clean
        else
            print(("^3[hype-consumables] Saved '%s' settings are invalid (%s), using config values^0"):format(section, tostring(field)))
        end
    end

    if saved.general then accept("general", validateGeneral(saved.general)) end
    if saved.categories then accept("categories", validateCategories(saved.categories, {})) end
    if saved.foods then accept("foods", validateFoods(saved.foods, overrides.categories or Config.Categories)) end

    ApplySettings(overrides)
    loaded = true
end

local function store(section, value)
    local ok, err
    if value == nil then
        ok, err = pcall(MySQL.update.await, "DELETE FROM `hype_consumables_settings` WHERE `key` = ?", { section })
    else
        ok, err = pcall(MySQL.update.await,
            "INSERT INTO `hype_consumables_settings` (`key`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)",
            { section, json.encode(value) })
    end

    if not ok then
        print(("^1[hype-consumables] Could not save '%s' settings: %s^0"):format(section, tostring(err)))
        return false
    end

    overrides[section] = value
    ApplySettings(overrides)
    RefreshFoodItems()
    TriggerLatentClientEvent("hype-consumables:client:settings", -1, 100000, overrides)
    return true
end

lib.callback.register("hype-consumables:server:settings", function()
    while not loaded do Wait(100) end
    return overrides
end)

local function canUse(source)
    return loaded and IsPlayerAceAllowed(source, ACE)
end

local function fail(error)
    return { success = false, error = error }
end

lib.addCommand(Admin.command, {
    help = "Hype Consumables admin panel",
    restricted = Admin.group,
}, function(source)
    if source > 0 then TriggerClientEvent("hype-consumables:client:open-admin", source) end
end)

lib.callback.register("hype-consumables:server:admin-data", function(source)
    if not canUse(source) then return fail("no_permission") end

    local settings, defaults, overridden = {}, {}, {}

    for _, section in ipairs(SettingsSections) do
        settings[section] = GetCurrentSettings(section)
        defaults[section] = GetDefaultSettings(section)
        overridden[section] = overrides[section] ~= nil
    end

    local Inventory = Modules.Server.Inventory
    local items, missing, foodCount, categoryCount = {}, 0, 0, 0

    for name in pairs(settings.foods) do
        local exists = Inventory.ItemExists(name)
        items[name] = { exists = exists, label = exists and Inventory.ItemLabel(name) or nil }
        foodCount += 1
        if not exists then missing += 1 end
    end

    for _ in pairs(settings.categories) do categoryCount += 1 end

    return {
        success = true,
        data = {
            settings = settings,
            defaults = defaults,
            overridden = overridden,
            items = items,
            inventory = Inventory.Name,
            framework = Framework.Name,
            stats = {
                foods = foodCount,
                missing = missing,
                categories = categoryCount,
                drops = GetFoodDropCount(),
                eating = CountEatingPlayers(),
                players = #GetPlayers(),
            },
        },
    }
end)

lib.callback.register("hype-consumables:server:admin-save", function(source, data)
    if not canUse(source) then return fail("no_permission") end
    if type(data) ~= "table" or not IsSettingsSection(data.section) then return fail("invalid_section") end

    local clean, field = validate(data.section, data.value)
    if not clean then return fail(("invalid:%s"):format(field or data.section)) end
    if not store(data.section, clean) then return fail("database") end

    Debug("success", "Admin %s (%s) saved '%s'", GetPlayerName(source), source, data.section)
    return { success = true }
end)

lib.callback.register("hype-consumables:server:admin-reset", function(source, data)
    if not canUse(source) then return fail("no_permission") end
    if type(data) ~= "table" or not IsSettingsSection(data.section) then return fail("invalid_section") end

    local section = data.section
    if section ~= "general" then
        local _, field = validate(section, GetDefaultSettings(section))
        if field then return fail(("invalid:%s"):format(field)) end
    end

    if not store(section, nil) then return fail("database") end

    Debug("success", "Admin %s (%s) reset '%s' to the config values", GetPlayerName(source), source, section)
    return { success = true }
end)

lib.callback.register("hype-consumables:server:admin-give", function(source, data)
    if not canUse(source) then return fail("no_permission") end
    if type(data) ~= "table" then return fail("invalid_item") end

    local Inventory = Modules.Server.Inventory
    local name, amount = data.name, number(data.count or 1, 1, 50, true)

    if not isName(name) or not GetFoodDef(name) or not amount then return fail("invalid_item") end
    if not Inventory.ItemExists(name) then return fail("item_missing") end
    if not Inventory.CanCarry(source, name, amount) or not Inventory.AddItem(source, name, amount) then return fail("no_space") end

    Debug("success", "Admin %s (%s) gave themselves %sx %s", GetPlayerName(source), source, amount, name)
    return { success = true }
end)
