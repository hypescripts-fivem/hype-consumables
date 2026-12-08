return {
    Debug = false,                -- Print debug messages to the server/client console

    Framework = 'auto',           -- 'auto' | 'qbx' | 'qb' | 'esx' | 'standalone' (auto detects qbx_core > qb-core > es_extended, else standalone)

    Inventory = 'auto',           -- 'auto' | 'ox_inventory' | 'ps-inventory' | 'jpr-inventory' | 'qb-inventory' (qb style inventories need qb-core)

    Notifications = 'auto',       -- 'auto' | 'okokNotify' | 'ps-ui' | 'ox_lib' (auto picks the first one running, else ox_lib)

    -- Keys used while eating (and while picking a player) are GTA controls. During that time they are
    -- disabled every frame (DisableControlAction) and read with IsDisabledControlJustPressed, so game
    -- actions bound to the same key (cover, horn, headlights ...) and other scripts can't interfere.
    -- controls: control IDs to disable (on foot / in vehicle variants of the same key), label: key shown in the UI.
    -- Control list: https://docs.fivem.net/docs/game-references/controls/
    Controls = {
        bite = { label = 'E', controls = { 38, 51, 86 } },  -- Take a bite / sip (INPUT_PICKUP, INPUT_CONTEXT, INPUT_VEH_HORN)
        give = { label = 'H', controls = { 74, 104 } },     -- Give to someone / next player (INPUT_VEH_HEADLIGHT, INPUT_VEH_SHUFFLE)
        drop = { label = 'Q', controls = { 44, 85 } },      -- Put on the ground (INPUT_COVER, INPUT_VEH_RADIO_WHEEL)
        stop = { label = 'X', controls = { 73, 105 } },     -- Stop and put away (INPUT_VEH_DUCK, INPUT_VEH_DROP_PROJECTILE)
    },

    -- Offer keys are also needed while not eating (incoming offers). Players can rebind them under
    -- Settings > Key Bindings > FiveM.
    Keys = {
        accept = 'Y',             -- While picking: send the offer / otherwise accept an incoming offer
        decline = 'N',            -- While picking: cancel / otherwise decline an incoming offer
    },

    Consume = {
        biteTime = 2600,          -- ms, animation length of a bite when the food does not set its own
        biteOnStart = true,       -- Take the first bite as soon as the item is used (the rest are taken with the key)
        minBiteRatio = 0.7,       -- Server: minimum time between two bites is biteTime * this ratio (spam protection)
        allowInVehicle = true,
        allowSprint = false,      -- Allow sprinting during a bite
        cancelOnRagdoll = true,   -- Stop consuming on ragdoll / death / swimming / falling
    },

    -- Category defaults. A field set on the food itself overrides the category value.
    -- spoilTime is in seconds of REAL time (48 * 3600 = 2 days). perishable = false never spoils.
    Categories = {
        basic_drink = { perishable = false, unit = 'ml' },
        fresh_food = { perishable = true, spoilTime = 48 * 60 * 60, unit = 'g' },
        packaged_food = { perishable = true, spoilTime = 72 * 60 * 60, unit = 'g' },
        fresh_drink = { perishable = true, spoilTime = 24 * 60 * 60, unit = 'ml' },
        special_food = { perishable = true, spoilTime = 36 * 60 * 60, unit = 'g' },
    },

    Spoilage = {
        checkInterval = 5 * 60,   -- Seconds between periodic checks of online inventories and food on the ground
        allowConsume = false,     -- true = spoiled food can be eaten (with the penalties below)
        nutritionMultiplier = 0.25, -- Hunger / thirst value of spoiled food is multiplied by this
        healthLossPerBite = 4,    -- Health lost per bite of spoiled food
        spoiledItem = false,      -- e.g. 'spoiled_food': spoiled food turns into this item (can be set per food)
        labelSuffix = true,       -- Show the inventory label as "Burger (Spoiled)"
    },

    Transfer = {
        distance = 3.0,           -- Max distance between giver and receiver (m)
        timeout = 20,             -- Seconds until an unanswered offer counts as declined
        cooldown = 3,             -- Seconds between two offers from the same player
        showNames = false,        -- true = character names are shown in the list and the offer (false = server ID only)
    },

    Drops = {
        enabled = true,
        persist = true,           -- Food on the ground is restored after a server restart
        maxTotal = 150,           -- Max food on the ground in the whole world
        maxPerPlayer = 5,         -- Max food a single player can have on the ground at once
        lifetime = 60 * 60,       -- Seconds until food that nobody picks up is cleaned up (0 = never)
        removeSpoiled = false,    -- true = spoiled food is removed from the ground right away
        renderDistance = 40.0,    -- Props are spawned within this distance
        interactDistance = 2.0,   -- Target interaction distance
        placeDistance = 3.0,      -- Max distance between the player and the position the client reports
        fallbackProp = 'prop_cs_burger_01',
    },

    -- Low hunger / thirst effects (dizziness, blurred vision, stumbling ...). Event driven: the client only reacts
    -- when the framework reports a new hunger / thirst value (qbx_core:client:onSetMetaData, QBCore:Player:SetPlayerData,
    -- esx_status:onTick), there is no polling loop. All values below can also be changed in the admin panel (Rules).
    -- Each need has two stages; a stage starts when the value (0-100, 100 = full) drops BELOW `below` (0 = stage off).
    -- When hunger and thirst are both low, the worse stage wins.
    --   screen            looped screen effect (AnimpostfxPlay), "" = none         e.g. 'DrugsDrivingIn', 'DrugsMichaelAliensFight'
    --   timecycle         colour filter (SetTimecycleModifier), "" = none          e.g. 'spectator5', 'drug_wobbly', 'Drunk', 'hud_def_blur'
    --   timecycleStrength 0.0 - 1.0
    --   walk              walk clipset, "" = normal walk                          e.g. 'move_m@drunk@slightlydrunk', 'move_m@injured'
    --   shake             camera shake (ShakeGameplayCam), "" = none               e.g. 'DRUNK_SHAKE', 'HAND_SHAKE'
    --   shakeAmplitude    0.0 - 5.0 (0 = no shake)
    --   fallMin / fallMax seconds between dizzy falls (ragdoll), random in between; 0 = never
    Needs = {
        enabled = true,
        hunger = {
            enabled = true,
            mild = {
                below = 20, screen = '', timecycle = 'spectator5', timecycleStrength = 0.3,
                walk = 'move_m@drunk@slightlydrunk', shake = 'DRUNK_SHAKE', shakeAmplitude = 0.3, fallMin = 0, fallMax = 0,
            },
            severe = {
                below = 8, screen = 'DrugsDrivingIn', timecycle = 'spectator5', timecycleStrength = 0.6,
                walk = 'move_m@drunk@moderatedrunk', shake = 'DRUNK_SHAKE', shakeAmplitude = 0.9, fallMin = 90, fallMax = 180,
            },
        },
        thirst = {
            enabled = true,
            mild = {
                below = 20, screen = '', timecycle = 'drug_wobbly', timecycleStrength = 0.25,
                walk = 'move_m@drunk@slightlydrunk', shake = 'DRUNK_SHAKE', shakeAmplitude = 0.4, fallMin = 0, fallMax = 0,
            },
            severe = {
                below = 8, screen = 'DrugsDrivingIn', timecycle = 'drug_wobbly', timecycleStrength = 0.55,
                walk = 'move_m@drunk@verydrunk', shake = 'DRUNK_SHAKE', shakeAmplitude = 1.2, fallMin = 60, fallMax = 120,
            },
        },
    },

    -- In game admin panel (/consumablesadmin): edit foods (bites, amounts, nutrition, spoilage, animation,
    -- prop), add new foods, change categories and the rules below without a restart. Changes are saved in the
    -- `hype_consumables_settings` table and override config/foods.lua and this file until they are reset.
    Admin = {
        command = 'consumablesadmin',
        group = 'group.admin',    -- ACE group that may open the panel (add_principal identifier.xxx group.admin)
    },

    RateLimit = {
        callbacks = 250,          -- ms, minimum time between two critical requests of the same player
    },
}
