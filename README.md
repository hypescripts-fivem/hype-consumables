<div align="center">

<img src="tebex/thumbnail-1920x1080.png" alt="hype-consumables" width="100%">

# hype-consumables

**Portion based food & drink system for FiveM**

Food is eaten bite by bite instead of behind a single progress bar. The remaining grams / ml, the expiry date
and the item id live in the item metadata. Every calculation runs on the server; the NUI only displays.

![FiveM](https://img.shields.io/badge/FiveM-cerulean-f40552?style=flat-square)
![Lua](https://img.shields.io/badge/Lua-5.4-2c2d72?style=flat-square&logo=lua)
![Frameworks](https://img.shields.io/badge/ESX%20·%20QB%20·%20QBX%20·%20Standalone-auto%20detected-3b82f6?style=flat-square)
![Version](https://img.shields.io/badge/version-1.0.0-22c55e?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-eab308?style=flat-square)

[Features](#features) · [Screenshots](#screenshots) · [Installation](#installation) · [Configuration](#configuration) · [Controls](#controls) · [Developers](#developers)

</div>

---

## Support

This project is free and will stay that way. If it saved you some time and you'd like to say thanks, you can buy me a coffee. Most of what comes in is passed on to stray animals, children fighting cancer and women affected by violence, so even a small coffee goes a long way.

<a href="https://buymeacoffee.com/vezironidev"><img src=".github/assets/bmc-button.svg" alt="Buy me a coffee" height="48"></a>

## Features

| | |
| --- | --- |
| **Bite by bite** | A 200 g burger is eaten in 10 bites of 20 g; after 4 bites the inventory and the UI show 120 g. Bites are never taken automatically. |
| **Put away & continue** | Stop at any time. The rest stays in the inventory and using the item again continues where you left off. |
| **Give to players** | Offer food to a nearby player; once accepted it is moved atomically on the server. |
| **Food on the ground** | Dropped food stays in the world as a prop, can be inspected and picked up, and survives server restarts. |
| **Real time spoilage** | Food spoils by category in real time (fresh 48 h, packaged 72 h, fresh drinks 24 h, water never). |
| **13 ready items** | Burger, sandwich, hot dog, taco, fries, donut, chips, Ego Bar, water, Sprunk, eCola, coffee and grape juice, with animations, props and inventory images. |
| **Easy to extend** | New food is a single entry in `config/foods.lua`, no code required. |
| **Rich item info** | Remaining amount, expiry date and a *(Spoiled)* suffix in the inventory; on ox_inventory the weight and durability bar follow the remaining amount. |
| **Secure** | Bite sequence numbers, rate limits, item locks during offers and no client supplied metadata. |
| **Optimized** | Ground props are only spawned near players and spoilage is stored as a timestamp. |

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="tebex/screenshots/01-consume.png" alt="Eating"></td>
    <td width="50%"><img src="tebex/screenshots/03-transfer.png" alt="Give to a player"></td>
  </tr>
  <tr>
    <td align="center"><sub>Eating bite by bite</sub></td>
    <td align="center"><sub>Picking who gets it</sub></td>
  </tr>
  <tr>
    <td><img src="tebex/screenshots/04-offer.png" alt="Food offer"></td>
    <td><img src="tebex/screenshots/05-inspect.png" alt="Food on the ground"></td>
  </tr>
  <tr>
    <td align="center"><sub>Incoming food offer</sub></td>
    <td align="center"><sub>Inspecting food on the ground</sub></td>
  </tr>
</table>

<details>
<summary><b>More screenshots</b></summary>
<br>

<table>
  <tr>
    <td width="50%"><img src="tebex/screenshots/02-biting.png" alt="Taking a bite"></td>
    <td width="50%"><img src="tebex/screenshots/06-water.png" alt="Water"></td>
  </tr>
  <tr>
    <td align="center"><sub>Taking a bite</sub></td>
    <td align="center"><sub>Water never spoils</sub></td>
  </tr>
  <tr>
    <td><img src="tebex/screenshots/07-coffee.png" alt="Coffee"></td>
    <td><img src="tebex/screenshots/08-spoiled.png" alt="Spoiled food"></td>
  </tr>
  <tr>
    <td align="center"><sub>Fresh drink, spoils soon</sub></td>
    <td align="center"><sub>Spoiled food</sub></td>
  </tr>
</table>

</details>

## Requirements

| Type | Supported | Notes |
| --- | --- | --- |
| Required | [`ox_lib`](https://github.com/overextended/ox_lib/releases/latest), [`oxmysql`](https://github.com/overextended/oxmysql/releases/latest) | Hard dependencies |
| Inventory | `ox_inventory`, `ps-inventory`, `jpr-inventory`, `qb-inventory` | Detected in this order. qb style inventories need `qb-core` |
| Framework | `qbx_core`, `qb-core`, `es_extended` | Detected in this order, otherwise runs standalone |
| Target | `ox_target`, `qb-target` | Needed to inspect / pick up food on the ground |
| Notifications | `okokNotify`, `ps-ui`, `ox_lib` | Picks the first one running, else `ox_lib` |

> [!NOTE]
> qb style inventories only run on `qb-core`; ESX and standalone servers need `ox_inventory`.

## Installation

> [!IMPORTANT]
> The resource folder **must** be named `hype-consumables`, otherwise the item exports and NUI callbacks will not resolve.

**1. Download** or clone this repository and place it in your `resources` folder.

**2. Start it** in `server.cfg`, after its dependencies:

```cfg
ensure ox_lib
ensure oxmysql
ensure qbx_core          # or qb-core / es_extended (optional)
ensure ox_inventory      # or qb-inventory / ps-inventory / jpr-inventory
ensure ox_target         # or qb-target
ensure hype-consumables
```

**3. Add the items** for your inventory (only one of them):

<details>
<summary><b>ox_inventory</b></summary>

Add the content of [`INSTALL/ox_inventory.lua`](INSTALL/ox_inventory.lua) to the `return { ... }` table in `ox_inventory/data/items.lua`.
`burger`, `sprunk`, `water`, `sandwich`, `coffee` and `grapejuice` already exist there; replace their definitions with the ones in the file.

```lua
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
```

Copy `INSTALL/item-images/*.png` to `ox_inventory/web/images/`.

</details>

<details>
<summary><b>qb-inventory / ps-inventory / jpr-inventory</b></summary>

Add the content of [`INSTALL/qb_inventory.lua`](INSTALL/qb_inventory.lua) to `qb-core/shared/items.lua`, replacing the existing definitions of the same items.

```lua
burger = { name = 'burger', label = 'Burger', weight = 220, type = 'item', image = 'burger.png', unique = true, useable = true, shouldClose = true, description = 'Freshly made burger. Eaten bite by bite.' },
```

Copy `INSTALL/item-images/*.png` to `qb-inventory/html/images/` (or your inventory's image folder).

Remove other usable item registrations of these items (e.g. `qb-smallresources` consumables).

</details>

**4. Database:** the only table (`hype_consumables_drops`, food on the ground) is created automatically on the first start.
Run [`INSTALL/install.sql`](INSTALL/install.sql) manually if the database user has no `CREATE` permission.

**5. Set the language** (`en` and `tr` included, add more in `locales/`):

```cfg
setr ox:locale "en"
```

### Inventories

| | ox_inventory | qb-inventory / ps-inventory / jpr-inventory |
| --- | --- | --- |
| Item use | `client.export` of the item definition | `QBCore.Functions.CreateUseableItem` |
| Metadata | Item `metadata` | Item `info` |
| Stacking | Sealed packages stack, opened food gets its own slot | Every food is `unique` (stacking ignores `info`) |
| New items | Metadata is created by the `createItem` hook | Metadata is created on first use or when the player joins |
| Locks | The `swapItems` hook blocks moving an offered item and ends eating when the item leaves your hands | No hooks; changes are caught when the offer is accepted or on the next bite |
| Extras | Remaining weight, percentage bar, right click give / drop buttons | Give / drop with the keys while eating |

With ox_inventory, item use goes through `client.export`, so framework consumable registrations for the same items (e.g. `qbx_consumables`) are never reached.

### Frameworks

| Framework | Hunger / thirst | Identifier |
| --- | --- | --- |
| `qbx_core` | Player state bag + metadata | `citizenid` |
| `qb-core` | Metadata + `hud:client:UpdateNeeds` | `citizenid` |
| `es_extended` | `esx_status` client events (0 - 1,000,000 scale) | `identifier` |
| Standalone | Server event `hype-consumables:server:addStatus` | `license2` / `license` |

Standalone servers have no built-in hunger / thirst, so apply the values from your own status or HUD resource:

```lua
AddEventHandler('hype-consumables:server:addStatus', function(playerId, hunger, thirst)
    -- hunger / thirst are on a 0-100 scale, negative values remove
end)
```

## Configuration

Everything lives in [`config/config.lua`](config/config.lua) and [`config/foods.lua`](config/foods.lua). The most important options:

| Option | Description |
| --- | --- |
| `Framework` / `Inventory` / `Notifications` | `'auto'` or a forced resource |
| `Controls` | GTA controls used while eating (bite, give, drop, stop) and the key shown in the UI |
| `Keys` | Offer keys (accept / decline), rebindable by players |
| `Consume` | Bite time, first bite on use, spam protection, vehicle / sprint / ragdoll rules |
| `Categories` | Default unit, perishability and spoil time per category |
| `Spoilage` | Check interval, whether spoiled food can be eaten, its penalties and an optional spoiled item |
| `Transfer` | Give distance, offer timeout, cooldown and whether character names are shown |
| `Drops` | Food on the ground: persistence, world / player limits, lifetime, render and interact distance |
| `RateLimit` | Minimum time between two critical requests of the same player |

<details>
<summary><b>Example: adding a food</b></summary>

Add an entry to `config/foods.lua`:

```lua
pizza_slice = {
    label = 'Pizza Slice',
    category = 'fresh_food',      -- config.lua > Categories (spoil time comes from here)
    defaultWeight = 140,          -- starting amount
    biteSize = 35,                -- per bite (or bites = 4)
    hungerPerBite = 6,            -- or hungerPerUse = 24 (value of the whole item)
    spoilTime = 24 * 60 * 60,     -- optional: overrides the category
    animation = { dict = 'mp_player_inteat@burger', clip = 'mp_player_int_eat_burger' },
    prop = { model = 'prop_cs_burger_01', bone = 18905, pos = vec3(0.13, 0.05, 0.02), rot = vec3(-50.0, 16.0, 60.0) },
},
```

Then add an item with the same name to your inventory (copy an entry from `INSTALL/ox_inventory.lua` or `INSTALL/qb_inventory.lua`).

Without `defaultWeight` the item is consumed in one go. When the last bite is smaller than `biteSize`, only the rest is eaten and its hunger / thirst value is applied proportionally.
Missing prop models are detected with `IsModelInCdimage`: no prop is shown in the hand and `Drops.fallbackProp` is used on the ground.

</details>

## Controls

The UI is a small panel in the bottom right corner. No mouse or cursor is used; every action is a key and shown as a hint.

| Key | Action |
| --- | --- |
| Use the item | Start eating (the first bite is taken right away, `Consume.biteOnStart`) |
| <kbd>E</kbd> | Take a bite / sip (or use the item again) |
| <kbd>Q</kbd> | Put on the ground |
| <kbd>X</kbd> | Stop and put away |
| <kbd>H</kbd> | Give to someone: opens the nearby list, again selects the next player |
| <kbd>Y</kbd> / <kbd>N</kbd> | Send / cancel an offer, accept / decline an incoming one |
| Right click in the inventory | Give / drop (ox_inventory) |
| Target | **Inspect** / **Pick up** food on the ground |

The eating keys are GTA controls. While eating or picking a player they are disabled every frame and read with `IsDisabledControlJustPressed`,
so game actions on the same key and other scripts can't interfere. While not eating they belong to the game.
The offer keys are registered as key mappings that players can rebind under *Settings → Key Bindings → FiveM*.

## Developers

All exports are called through `exports["hype-consumables"]`.

| Export | Side | Description |
| --- | --- | --- |
| `useFood(data, slot)` | client | Use the food in a slot (called from ox_inventory `client.export`) |
| `giveFood(slot)` | client | Open the give list for the food in a slot |
| `dropFood(slot)` | client | Put the food in a slot on the ground |
| `GetFoodInfo(source, slot)` | server | Summary of the food in a player's slot: remaining amount, expiry, ... |
| `IsFood(itemName)` | server | Whether an item is handled by this resource |

When another resource adds a food item (shops, crafting, jobs), its metadata is created automatically: right away through the `createItem` hook on ox_inventory,
on first use or when the player joins on qb style inventories.

<details>
<summary><b>Item metadata</b></summary>

| Field | Description |
| --- | --- |
| `amount` / `initialAmount` | Remaining / starting grams (ml) |
| `createdAt` / `expiresAt` | Real time (`os.time`); unchanged by giving, dropping and picking up |
| `isPerishable` / `foodCategory` | Perishability and category |
| `foodId` | Unique id given on the first bite. Sealed packages have none, so packages created together stack. |
| `spoiled` | Marked as spoiled |
| `weight` / `durability` | ox_inventory: extra weight of the remaining amount and the remaining percentage bar |
| `description` / `label` | Remaining amount, expiry date and the "(Spoiled)" suffix |

</details>

<details>
<summary><b>Structure</b></summary>

```
config/config.lua        general settings, category defaults, keys, limits
config/foods.lua         food definitions
shared/                  locale, Debug, food definitions and bite / nutrition math
frameworks/              framework detection and qbx_core / qb-core / es_extended / standalone bridges
modules/inventory/       inventory detection and ox_inventory / qb style adapters (slot metadata, hooks, item use)
modules/target/          ox_target / qb-target
modules/notify/          okokNotify / ps-ui / ox_lib
client/                  consume session, transfer picker, ground props, keys, NUI
server/                  metadata, consume sessions, transfers, drops, spoilage
INSTALL/                 ox_inventory and qb-core item definitions, item images, SQL
locales/*.json           all texts (Lua and UI share the same files)
web/                     Vue 3 + TypeScript + Pinia + Tailwind (Vite)
```

</details>

<details>
<summary><b>Building the UI</b></summary>

The interface ships prebuilt in `web/build`. To modify it, edit the Vue source in `web/` and rebuild:

```bash
cd web
pnpm install
pnpm build
```

</details>

## Limitations

- qb style inventories only run on `qb-core`; ESX and standalone servers need ox_inventory.
- Food inside offline players' inventories and stashes is not walked by the periodic check. Spoilage is stored as a timestamp, so it is applied on the next use or when the player joins.

## License

Released under the [MIT License](LICENSE).

<div align="center">
<sub>Made by <b>HypeScripts</b></sub>
</div>
