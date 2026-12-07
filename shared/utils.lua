local Config <const> = require "config.config"
local Foods <const> = require "config.foods"

local debugStatus <const> = {
    ["success"] = "^2[SUCCESS]^0",
    ["error"] = "^1[ERROR]^0",
    ["warning"] = "^3[WARNING]^0",
    ["info"] = "^4[INFO]^0",
}

local context <const> = IsDuplicityVersion() and "SERVER" or "CLIENT"

--- Prints a formatted debug message when Config.Debug is enabled.
---@param status "success"|"error"|"warning"|"info"
---@param message string A string.format pattern.
---@param ... any Format arguments.
---@return nil
function Debug(status, message, ...)
    if not Config.Debug then return end

    local prefix = debugStatus[status] or ("^7[" .. tostring(status) .. "]^0")
    local body = tostring(message or "")

    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, body, ...)
        body = ok and formatted or body
    end

    print("[DEBUG:" .. context .. "] " .. prefix .. " " .. body)
end

---@class FoodDef
---@field name string
---@field label string
---@field category string
---@field unit string
---@field total integer Starting amount
---@field biteSize integer
---@field bites integer
---@field single boolean Consumed in one go
---@field biteTime integer
---@field hungerPerBite number?
---@field thirstPerBite number?
---@field hungerPerUse number?
---@field thirstPerUse number?
---@field perishable boolean
---@field spoilTime integer?
---@field spoiledItem string|false
---@field emptyItem string?
---@field animation { dict: string, clip: string, flag: integer }?
---@field prop { model: string, bone: integer, pos: vector3, rot: vector3 }?
---@field dropProp string?

local function toVec3(value)
    if type(value) == "vector3" then return value end
    if type(value) == "table" then
        return vec3(tonumber(value.x or value[1]) or 0.0, tonumber(value.y or value[2]) or 0.0, tonumber(value.z or value[3]) or 0.0)
    end
    return vec3(0.0, 0.0, 0.0)
end

local function resolveFood(name, def)
    local category = Config.Categories[def.category] or {}
    local single = not def.defaultWeight
    local total = single and 1 or math.max(1, math.floor(def.defaultWeight))

    local biteSize = def.biteSize or (def.bites and total / def.bites) or total
    biteSize = math.max(1, math.min(total, math.floor(biteSize + 0.5)))

    local perishable = def.perishable
    if perishable == nil then perishable = category.perishable == true end

    local spoilTime = def.spoilTime or category.spoilTime
    if not perishable or not spoilTime then
        perishable, spoilTime = false, nil
    end

    local spoiledItem = def.spoiledItem
    if spoiledItem == nil then spoiledItem = Config.Spoilage.spoiledItem end

    local animation = def.animation
    if animation then
        animation = { dict = animation.dict, clip = animation.clip, flag = animation.flag or 49 }
    end

    local prop = def.prop
    if prop and prop.model then
        prop = { model = prop.model, bone = tonumber(prop.bone) or 18905, pos = toVec3(prop.pos), rot = toVec3(prop.rot) }
    else
        prop = nil
    end

    return {
        name = name,
        label = def.label or name,
        category = def.category or "special_food",
        unit = single and "portion" or (def.unit or category.unit or "g"),
        total = total,
        biteSize = biteSize,
        bites = math.ceil(total / biteSize),
        single = single,
        biteTime = def.biteTime or Config.Consume.biteTime,
        hungerPerBite = def.hungerPerBite,
        thirstPerBite = def.thirstPerBite,
        hungerPerUse = def.hungerPerUse,
        thirstPerUse = def.thirstPerUse,
        perishable = perishable,
        spoilTime = spoilTime,
        spoiledItem = spoiledItem or false,
        emptyItem = def.emptyItem,
        animation = animation,
        prop = prop,
        dropProp = def.dropProp or (prop and prop.model),
    }
end

local rawFoods = Foods
local foods = {}

function SetFoodDefinitions(raw)
    rawFoods = raw
    local resolved = {}
    for name, def in pairs(raw) do resolved[name] = resolveFood(name, def) end
    foods = resolved
end

function GetRawFoods()
    return rawFoods
end

SetFoodDefinitions(Foods)

--- Returns the resolved definition of a food item.
---@param name string? The item name.
---@return FoodDef? def The definition, or nil when the item is not a food.
function GetFoodDef(name)
    return name and foods[name] or nil
end

--- Returns the item names of every configured food.
---@return string[] names
function GetFoodNames()
    local names = {}
    for name in pairs(foods) do names[#names + 1] = name end
    return names
end

--- Returns how many bites are left for the remaining amount (the last bite may be smaller).
---@param def FoodDef
---@param amount number The remaining amount.
---@return integer bites
function GetBitesLeft(def, amount)
    if amount <= 0 then return 0 end
    return math.ceil(amount / def.biteSize - 1e-9)
end

--- Returns the amount of the next bite: a full bite, or everything that is left when that is less.
---@param def FoodDef
---@param amount number The remaining amount.
---@return number bite
function GetNextBite(def, amount)
    return math.min(def.biteSize, amount)
end

--- Returns the hunger and thirst value of a consumed amount.
---@param def FoodDef
---@param consumed number The consumed amount.
---@return number hunger
---@return number thirst
function GetFoodNutrition(def, consumed)
    ---@param perBite number?
    ---@param perUse number?
    ---@return number
    local function value(perBite, perUse)
        if perBite then return perBite * consumed / def.biteSize end
        if perUse then return perUse * consumed / def.total end
        return 0
    end

    return value(def.hungerPerBite, def.hungerPerUse), value(def.thirstPerBite, def.thirstPerUse)
end
