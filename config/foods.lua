--[[
    Food / drink definitions. Key = inventory item name (INSTALL/ox_inventory.lua, INSTALL/qb_inventory.lua).

    label           Display name (the ox_inventory label is used when it exists)
    category        Key of config.lua > Categories (spoil time and unit defaults)
    defaultWeight   Starting amount (g / ml). Without it the item is consumed in one go.
    biteSize        Amount per bite / sip. Number of bites = ceil(defaultWeight / biteSize)
    bites           Number of bites instead of biteSize (biteSize = defaultWeight / bites)
    biteTime        Length of a bite (ms), defaults to Config.Consume.biteTime

    hungerPerBite / thirstPerBite   Value of a full bite (0-100 scale). A smaller last bite is applied proportionally.
    hungerPerUse / thirstPerUse     Value of the whole item, split across the bites by amount.

    perishable      Overrides the category default (false = never spoils)
    spoilTime       Seconds, overrides the category default
    spoiledItem     Item the food turns into once spoiled (overrides Config.Spoilage.spoiledItem)
    emptyItem       Item given when fully consumed (e.g. an empty bottle). Must exist in ox_inventory.

    animation       { dict, clip, flag? }  (flag defaults to 49: upper body, plays while walking)
    prop            { model, bone, pos, rot } model held in the hand
    dropProp        Model used when placed on the ground (defaults to prop.model)
]]

local eat = { dict = 'mp_player_inteat@burger', clip = 'mp_player_int_eat_burger', flag = 49 }
local drink = { dict = 'mp_player_intdrink', clip = 'loop_bottle', flag = 49 }
local sip = { dict = 'amb@world_human_drinking@coffee@male@idle_a', clip = 'idle_c', flag = 49 }

return {
    burger = {
        label = 'Burger',
        category = 'fresh_food',
        defaultWeight = 200,
        biteSize = 20,
        hungerPerBite = 5,
        animation = eat,
        prop = { model = 'prop_cs_burger_01', bone = 18905, pos = vec3(0.13, 0.05, 0.02), rot = vec3(-50.0, 16.0, 60.0) },
    },

    sandwich = {
        label = 'Sandwich',
        category = 'fresh_food',
        defaultWeight = 180,
        biteSize = 30,
        hungerPerBite = 6,
        animation = eat,
        prop = { model = 'prop_sandwich_01', bone = 18905, pos = vec3(0.13, 0.05, 0.02), rot = vec3(-50.0, 16.0, 60.0) },
    },

    hotdog = {
        label = 'Hot Dog',
        category = 'fresh_food',
        defaultWeight = 150,
        biteSize = 25,
        hungerPerBite = 6,
        animation = eat,
        prop = { model = 'prop_cs_hotdog_01', bone = 60309, pos = vec3(-0.03, 0.01, -0.01), rot = vec3(95.1071, 94.7001, -66.9179) },
    },

    taco = {
        label = 'Taco',
        category = 'fresh_food',
        defaultWeight = 120,
        biteSize = 20,
        hungerPerBite = 5,
        animation = eat,
        prop = { model = 'prop_taco_01', bone = 60309, pos = vec3(-0.017, 0.007, -0.021), rot = vec3(107.9846, -105.0251, 55.7779) },
    },

    fries = {
        label = 'Fries',
        category = 'fresh_food',
        defaultWeight = 150,
        biteSize = 15,
        hungerPerBite = 3,
        animation = { dict = 'mp_player_inteat@burger', clip = 'mp_player_int_eat_burger_fp', flag = 49 },
        prop = { model = 'prop_food_bs_chips', bone = 18905, pos = vec3(0.09, -0.06, 0.05), rot = vec3(300.0, 150.0, 0.0) },
    },

    donut = {
        label = 'Donut',
        category = 'packaged_food',
        defaultWeight = 80,
        biteSize = 20,
        hungerPerBite = 4,
        animation = eat,
        prop = { model = 'prop_amb_donut', bone = 18905, pos = vec3(0.13, 0.05, 0.02), rot = vec3(-50.0, 16.0, 60.0) },
    },

    chips = {
        label = 'Chips',
        category = 'packaged_food',
        defaultWeight = 90,
        biteSize = 10,
        hungerPerBite = 2,
        animation = sip,
        prop = { model = 'v_ret_ml_chips2', bone = 28422, pos = vec3(0.01, -0.05, -0.1), rot = vec3(0.0, 0.0, 90.0) },
    },

    egobar = {
        label = 'Ego Bar',
        category = 'packaged_food',
        defaultWeight = 50,
        biteSize = 10,
        hungerPerBite = 3,
        animation = eat,
        prop = { model = 'prop_choc_ego', bone = 60309, pos = vec3(0.0, 0.0, 0.0), rot = vec3(0.0, 0.0, 0.0) },
    },

    water = {
        label = 'Water',
        category = 'basic_drink',
        perishable = false,
        defaultWeight = 500,
        biteSize = 100,
        thirstPerUse = 25,
        animation = drink,
        prop = { model = 'prop_ld_flow_bottle', bone = 18905, pos = vec3(0.12, 0.008, 0.03), rot = vec3(240.0, -60.0, 0.0) },
    },

    sprunk = {
        label = 'Sprunk',
        category = 'packaged_food',
        unit = 'ml',
        defaultWeight = 330,
        biteSize = 55,
        thirstPerBite = 6,
        animation = drink,
        prop = { model = 'v_res_tt_can03', bone = 18905, pos = vec3(0.12, 0.008, 0.03), rot = vec3(240.0, -60.0, 0.0) },
    },

    ecola = {
        label = 'eCola',
        category = 'packaged_food',
        unit = 'ml',
        defaultWeight = 330,
        biteSize = 55,
        thirstPerBite = 6,
        animation = drink,
        prop = { model = 'prop_ecola_can', bone = 18905, pos = vec3(0.12, 0.008, 0.03), rot = vec3(240.0, -60.0, 0.0) },
    },

    coffee = {
        label = 'Coffee',
        category = 'fresh_drink',
        defaultWeight = 250,
        biteSize = 50,
        thirstPerBite = 5,
        biteTime = 3200,
        animation = sip,
        prop = { model = 'p_amb_coffeecup_01', bone = 28422, pos = vec3(0.0, 0.0, 0.0), rot = vec3(0.0, 0.0, 0.0) },
    },

    grapejuice = {
        label = 'Grape Juice',
        category = 'fresh_drink',
        defaultWeight = 300,
        biteSize = 60,
        thirstPerBite = 6,
        animation = sip,
        prop = { model = 'prop_plastic_cup_02', bone = 28422, pos = vec3(0.0, 0.0, 0.0), rot = vec3(0.0, 0.0, 0.0) },
    },
}
