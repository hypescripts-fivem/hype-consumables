-- Add these to the return { ... } table in ox_inventory/data/items.lua.
-- burger, sprunk, water, sandwich, coffee and grapejuice ALREADY EXIST in ox_inventory:
-- delete their current definitions and REPLACE them with the ones below (a duplicate key keeps the last one).
--
-- weight       : packaging weight only. The food itself is added through metadata.weight (remaining g / ml),
--                so a half eaten burger is lighter.
-- consume = 0  : ox_inventory does not remove the item itself; hype-consumables handles consumption.
-- client.export: item use is fully handed to hype-consumables (framework consumable registrations are bypassed).
-- buttons      : right click menu in the inventory (give / drop).
--
-- Copy the images in INSTALL/item-images to ox_inventory/web/images.

['burger'] = {
    label = 'Burger',
    weight = 20,
    stack = true,
    close = true,
    consume = 0,
    description = 'Freshly made burger. Eaten bite by bite.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['sandwich'] = {
    label = 'Sandwich',
    weight = 15,
    stack = true,
    close = true,
    consume = 0,
    description = 'Fresh sandwich.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['hotdog'] = {
    label = 'Hot Dog',
    weight = 15,
    stack = true,
    close = true,
    consume = 0,
    description = 'Hot dog in a bun.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['taco'] = {
    label = 'Taco',
    weight = 10,
    stack = true,
    close = true,
    consume = 0,
    description = 'Fresh taco.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['fries'] = {
    label = 'Fries',
    weight = 15,
    stack = true,
    close = true,
    consume = 0,
    description = 'Hot french fries.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['donut'] = {
    label = 'Donut',
    weight = 10,
    stack = true,
    close = true,
    consume = 0,
    description = 'Packaged donut.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['chips'] = {
    label = 'Chips',
    weight = 10,
    stack = true,
    close = true,
    consume = 0,
    description = 'Packaged chips.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['egobar'] = {
    label = 'Ego Bar',
    weight = 5,
    stack = true,
    close = true,
    consume = 0,
    description = 'Chocolate bar.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['water'] = {
    label = 'Water',
    weight = 30,
    stack = true,
    close = true,
    consume = 0,
    description = 'Bottled water. Does not spoil.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['sprunk'] = {
    label = 'Sprunk',
    weight = 20,
    stack = true,
    close = true,
    consume = 0,
    description = 'Canned soda.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['ecola'] = {
    label = 'eCola',
    weight = 20,
    stack = true,
    close = true,
    consume = 0,
    description = 'Canned cola.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['coffee'] = {
    label = 'Coffee',
    weight = 20,
    stack = true,
    close = true,
    consume = 0,
    description = 'Hot coffee.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

['grapejuice'] = {
    label = 'Grape Juice',
    weight = 20,
    stack = true,
    close = true,
    consume = 0,
    description = 'Freshly squeezed grape juice.',
    client = {
        export = 'hype-consumables.useFood',
    },
    buttons = {
        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },
        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },
    },
},

-- Optional: with Config.Spoilage.spoiledItem = 'spoiled_food', spoiled food turns into this item.
['spoiled_food'] = {
    label = 'Spoiled Food',
    weight = 100,
    stack = true,
    close = true,
    description = 'Even the smell is unbearable. Not edible.',
},
