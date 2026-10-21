-- Add these to the QBShared.Items table in qb-core/shared/items.lua (qb-inventory, ps-inventory, jpr-inventory).
-- Replace the existing definitions of the same items.
--
-- unique = true : every food keeps its own slot. qb style inventories stack items by name only, so
--                 stacked food would share one amount / expiry date.
-- useable       : item use is registered by hype-consumables (QBCore.Functions.CreateUseableItem);
--                 remove other consumable registrations of these items (e.g. qb-smallresources/consumables).
-- weight        : packaging + full food amount. qb style inventories don't count the eaten part.

burger = { name = 'burger', label = 'Burger', weight = 220, type = 'item', image = 'burger.png', unique = true, useable = true, shouldClose = true, description = 'Freshly made burger. Eaten bite by bite.' },
sandwich = { name = 'sandwich', label = 'Sandwich', weight = 195, type = 'item', image = 'sandwich.png', unique = true, useable = true, shouldClose = true, description = 'Fresh sandwich.' },
hotdog = { name = 'hotdog', label = 'Hot Dog', weight = 165, type = 'item', image = 'hotdog.png', unique = true, useable = true, shouldClose = true, description = 'Hot dog in a bun.' },
taco = { name = 'taco', label = 'Taco', weight = 130, type = 'item', image = 'taco.png', unique = true, useable = true, shouldClose = true, description = 'Fresh taco.' },
fries = { name = 'fries', label = 'Fries', weight = 165, type = 'item', image = 'fries.png', unique = true, useable = true, shouldClose = true, description = 'Hot french fries.' },
donut = { name = 'donut', label = 'Donut', weight = 90, type = 'item', image = 'donut.png', unique = true, useable = true, shouldClose = true, description = 'Packaged donut.' },
chips = { name = 'chips', label = 'Chips', weight = 100, type = 'item', image = 'chips.png', unique = true, useable = true, shouldClose = true, description = 'Packaged chips.' },
egobar = { name = 'egobar', label = 'Ego Bar', weight = 55, type = 'item', image = 'egobar.png', unique = true, useable = true, shouldClose = true, description = 'Chocolate bar.' },
water = { name = 'water', label = 'Water', weight = 530, type = 'item', image = 'water.png', unique = true, useable = true, shouldClose = true, description = 'Bottled water. Does not spoil.' },
sprunk = { name = 'sprunk', label = 'Sprunk', weight = 350, type = 'item', image = 'sprunk.png', unique = true, useable = true, shouldClose = true, description = 'Canned soda.' },
ecola = { name = 'ecola', label = 'eCola', weight = 350, type = 'item', image = 'ecola.png', unique = true, useable = true, shouldClose = true, description = 'Canned cola.' },
coffee = { name = 'coffee', label = 'Coffee', weight = 270, type = 'item', image = 'coffee.png', unique = true, useable = true, shouldClose = true, description = 'Hot coffee.' },
grapejuice = { name = 'grapejuice', label = 'Grape Juice', weight = 320, type = 'item', image = 'grapejuice.png', unique = true, useable = true, shouldClose = true, description = 'Freshly squeezed grape juice.' },

-- Optional: with Config.Spoilage.spoiledItem = 'spoiled_food', spoiled food turns into this item.
spoiled_food = { name = 'spoiled_food', label = 'Spoiled Food', weight = 100, type = 'item', image = 'spoiled_food.png', unique = false, useable = false, shouldClose = true, description = 'Even the smell is unbearable. Not edible.' },
