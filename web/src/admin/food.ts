import type { Category, FoodDef, GeneralSettings } from './types';

export const clone = <T>(value: T): T => JSON.parse(JSON.stringify(value ?? null));

export function stableStringify(value: unknown): string {
    if (Array.isArray(value)) return `[${value.map(stableStringify).join(',')}]`;
    if (value && typeof value === 'object') {
        const entries = Object.keys(value as object)
            .filter((key) => (value as Record<string, unknown>)[key] !== undefined)
            .sort()
            .map((key) => `${JSON.stringify(key)}:${stableStringify((value as Record<string, unknown>)[key])}`);
        return `{${entries.join(',')}}`;
    }
    return JSON.stringify(value ?? null);
}

export function setOptional<T extends object, K extends keyof T>(target: T, key: K, value: T[K] | undefined) {
    if (value === undefined) delete target[key];
    else target[key] = value;
}

export interface FoodInfo {
    single: boolean;
    unit: 'g' | 'ml' | 'portion';
    total: number;
    biteSize: number;
    bites: number;
    lastBite: number;
    biteTime: number;
    hunger: number;
    thirst: number;
    perishable: boolean;
    spoilTime?: number;
}

export function resolveFood(def: FoodDef, categories: Record<string, Category>, general?: GeneralSettings): FoodInfo {
    const category = categories[def.category];
    const single = !def.defaultWeight;
    const total = single ? 1 : Math.max(1, Math.floor(def.defaultWeight!));

    let biteSize = def.biteSize ?? (def.bites ? total / def.bites : total);
    biteSize = Math.max(1, Math.min(total, Math.floor(biteSize + 0.5)));

    const bites = Math.ceil(total / biteSize);
    const lastBite = total - biteSize * (bites - 1);

    const value = (perBite?: number, perUse?: number) => {
        if (perBite !== undefined) return (perBite * total) / biteSize;
        return perUse ?? 0;
    };

    let perishable = def.perishable ?? category?.perishable === true;
    let spoilTime = def.spoilTime ?? category?.spoilTime;
    if (!perishable || !spoilTime) {
        perishable = false;
        spoilTime = undefined;
    }

    return {
        single,
        unit: single ? 'portion' : (def.unit ?? category?.unit ?? 'g'),
        total,
        biteSize,
        bites,
        lastBite,
        biteTime: def.biteTime ?? general?.consume.biteTime ?? 2600,
        hunger: Math.round(value(def.hungerPerBite, def.hungerPerUse) * 10) / 10,
        thirst: Math.round(value(def.thirstPerBite, def.thirstPerUse) * 10) / 10,
        perishable,
        spoilTime,
    };
}

export const NAME_PATTERN = /^[A-Za-z0-9_-]{1,64}$/;

export interface AnimPreset {
    key: string;
    dict: string;
    clip: string;
    flag: number;
}

export const animPresets: AnimPreset[] = [
    { key: 'eat', dict: 'mp_player_inteat@burger', clip: 'mp_player_int_eat_burger', flag: 49 },
    { key: 'eat_fp', dict: 'mp_player_inteat@burger', clip: 'mp_player_int_eat_burger_fp', flag: 49 },
    { key: 'drink', dict: 'mp_player_intdrink', clip: 'loop_bottle', flag: 49 },
    { key: 'sip', dict: 'amb@world_human_drinking@coffee@male@idle_a', clip: 'idle_c', flag: 49 },
];

export const bones = [
    { value: 18905, key: 'left_hand' },
    { value: 57005, key: 'right_hand' },
    { value: 60309, key: 'left_hand_ik' },
    { value: 28422, key: 'right_hand_ph' },
    { value: 31086, key: 'head' },
];

const luaString = (value: string) => `'${value.replace(/\\/g, '\\\\').replace(/'/g, "\\'")}'`;

export function itemSnippet(name: string, def: FoodDef, inventory: string): string {
    const label = luaString(def.label || name);

    if (inventory === 'ox_inventory') {
        return [
            `['${name}'] = {`,
            `    label = ${label},`,
            `    weight = 20,`,
            `    stack = true,`,
            `    close = true,`,
            `    consume = 0,`,
            `    client = {`,
            `        export = 'hype-consumables.useFood',`,
            `    },`,
            `    buttons = {`,
            `        { label = 'Give to someone', action = function(slot) exports['hype-consumables']:giveFood(slot) end },`,
            `        { label = 'Put on the ground', action = function(slot) exports['hype-consumables']:dropFood(slot) end },`,
            `    },`,
            `},`,
        ].join('\n');
    }

    const weight = 20 + (def.defaultWeight ?? 0);
    return `${name} = { name = '${name}', label = ${label}, weight = ${weight}, type = 'item', image = '${name}.png', unique = true, useable = true, shouldClose = true, description = '' },`;
}

export async function copyText(value: string): Promise<boolean> {
    try {
        await navigator.clipboard.writeText(value);
        return true;
    } catch {
        const area = document.createElement('textarea');
        area.value = value;
        area.style.position = 'fixed';
        area.style.opacity = '0';
        document.body.appendChild(area);
        area.select();
        const ok = document.execCommand('copy');
        area.remove();
        return ok;
    }
}

export function formatDuration(seconds: number | undefined, t: (key: string, ...args: (string | number)[]) => string): string {
    if (!seconds) return t('admin.common.never');
    const hours = seconds / 3600;
    if (hours >= 48 && hours % 24 === 0) return t('ui.days', hours / 24);
    if (hours >= 1) return t('ui.hours', Math.round(hours * 10) / 10);
    return t('ui.minutes', Math.round(seconds / 60));
}
