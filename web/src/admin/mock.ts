import type { AdminData, SettingsMap } from './types';

function settings(): SettingsMap {
    const eat = { dict: 'mp_player_inteat@burger', clip: 'mp_player_int_eat_burger', flag: 49 };
    const drink = { dict: 'mp_player_intdrink', clip: 'loop_bottle', flag: 49 };
    const sip = { dict: 'amb@world_human_drinking@coffee@male@idle_a', clip: 'idle_c', flag: 49 };
    const hand = { bone: 18905, pos: { x: 0.13, y: 0.05, z: 0.02 }, rot: { x: -50, y: 16, z: 60 } };

    return {
        foods: {
            burger: { label: 'Burger', category: 'fresh_food', defaultWeight: 200, biteSize: 20, hungerPerBite: 5, animation: eat, prop: { model: 'prop_cs_burger_01', ...hand } },
            sandwich: { label: 'Sandwich', category: 'fresh_food', defaultWeight: 180, biteSize: 30, hungerPerBite: 6, animation: eat, prop: { model: 'prop_sandwich_01', ...hand } },
            donut: { label: 'Donut', category: 'packaged_food', defaultWeight: 80, biteSize: 20, hungerPerBite: 4, animation: eat, prop: { model: 'prop_amb_donut', ...hand } },
            water: {
                label: 'Water', category: 'basic_drink', perishable: false, defaultWeight: 500, biteSize: 100, thirstPerUse: 25, animation: drink,
                prop: { model: 'prop_ld_flow_bottle', bone: 18905, pos: { x: 0.12, y: 0.008, z: 0.03 }, rot: { x: 240, y: -60, z: 0 } },
            },
            sprunk: {
                label: 'Sprunk', category: 'packaged_food', unit: 'ml', defaultWeight: 330, biteSize: 55, thirstPerBite: 6, animation: drink,
                prop: { model: 'v_res_tt_can03', bone: 18905, pos: { x: 0.12, y: 0.008, z: 0.03 }, rot: { x: 240, y: -60, z: 0 } },
            },
            coffee: {
                label: 'Coffee', category: 'fresh_drink', defaultWeight: 250, biteSize: 50, thirstPerBite: 5, biteTime: 3200, animation: sip,
                prop: { model: 'p_amb_coffeecup_01', bone: 28422, pos: { x: 0, y: 0, z: 0 }, rot: { x: 0, y: 0, z: 0 } },
            },
            pizza_slice: { label: 'Pizza Slice', category: 'fresh_food', defaultWeight: 140, bites: 4, hungerPerUse: 20, animation: eat },
        },
        categories: {
            basic_drink: { perishable: false, unit: 'ml' },
            fresh_food: { perishable: true, spoilTime: 48 * 3600, unit: 'g' },
            packaged_food: { perishable: true, spoilTime: 72 * 3600, unit: 'g' },
            fresh_drink: { perishable: true, spoilTime: 24 * 3600, unit: 'ml' },
            special_food: { perishable: true, spoilTime: 36 * 3600, unit: 'g' },
        },
        general: {
            consume: { biteTime: 2600, biteOnStart: true, minBiteRatio: 0.7, allowInVehicle: true, allowSprint: false, cancelOnRagdoll: true },
            spoilage: { checkInterval: 300, allowConsume: false, nutritionMultiplier: 0.25, healthLossPerBite: 4, spoiledItem: false, labelSuffix: true },
            transfer: { distance: 3, timeout: 20, cooldown: 3, showNames: false },
            drops: { maxTotal: 150, maxPerPlayer: 5, lifetime: 3600, removeSpoiled: false },
            needs: { enabled: true },
            hunger: { enabled: true },
            hungerMild: { below: 20, screen: '', timecycle: 'spectator5', timecycleStrength: 0.3, walk: 'move_m@drunk@slightlydrunk', shake: 'DRUNK_SHAKE', shakeAmplitude: 0.3, fallMin: 0, fallMax: 0 },
            hungerSevere: { below: 8, screen: 'DrugsDrivingIn', timecycle: 'spectator5', timecycleStrength: 0.6, walk: 'move_m@drunk@moderatedrunk', shake: 'DRUNK_SHAKE', shakeAmplitude: 0.9, fallMin: 90, fallMax: 180 },
            thirst: { enabled: true },
            thirstMild: { below: 20, screen: '', timecycle: 'drug_wobbly', timecycleStrength: 0.25, walk: 'move_m@drunk@slightlydrunk', shake: 'DRUNK_SHAKE', shakeAmplitude: 0.4, fallMin: 0, fallMax: 0 },
            thirstSevere: { below: 8, screen: 'DrugsDrivingIn', timecycle: 'drug_wobbly', timecycleStrength: 0.55, walk: 'move_m@drunk@verydrunk', shake: 'DRUNK_SHAKE', shakeAmplitude: 1.2, fallMin: 60, fallMax: 120 },
        },
    };
}

export function mockData(): AdminData {
    const current = settings();
    const items: AdminData['items'] = {};
    for (const name of Object.keys(current.foods)) items[name] = { exists: name !== 'pizza_slice', label: current.foods[name].label };

    return {
        settings: current,
        defaults: settings(),
        overridden: { foods: true, categories: false, general: false },
        items,
        inventory: 'ox_inventory',
        framework: 'qbx_core',
        stats: { foods: 7, missing: 1, categories: 5, drops: 12, eating: 3, players: 48 },
    };
}
