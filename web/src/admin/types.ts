export type AdminPage = 'overview' | 'foods' | 'categories' | 'general';
export type Section = 'foods' | 'categories' | 'general';
export const sections: Section[] = ['foods', 'categories', 'general'];

export interface Vec3 {
    x: number;
    y: number;
    z: number;
}

export interface FoodDef {
    label: string;
    category: string;
    unit?: 'g' | 'ml';
    defaultWeight?: number;
    biteSize?: number;
    bites?: number;
    biteTime?: number;
    hungerPerBite?: number;
    thirstPerBite?: number;
    hungerPerUse?: number;
    thirstPerUse?: number;
    perishable?: boolean;
    spoilTime?: number;
    spoiledItem?: string | false;
    emptyItem?: string;
    animation?: { dict: string; clip: string; flag?: number };
    prop?: { model: string; bone: number; pos: Vec3; rot: Vec3 };
    dropProp?: string;
}

export interface Category {
    perishable: boolean;
    spoilTime?: number;
    unit: 'g' | 'ml';
}

export interface NeedStage {
    below: number;
    screen: string;
    timecycle: string;
    timecycleStrength: number;
    walk: string;
    shake: string;
    shakeAmplitude: number;
    fallMin: number;
    fallMax: number;
}

export type NeedKey = 'hunger' | 'thirst';

export interface GeneralSettings {
    consume: { biteTime: number; biteOnStart: boolean; minBiteRatio: number; allowInVehicle: boolean; allowSprint: boolean; cancelOnRagdoll: boolean };
    spoilage: { checkInterval: number; allowConsume: boolean; nutritionMultiplier: number; healthLossPerBite: number; spoiledItem: string | false; labelSuffix: boolean };
    transfer: { distance: number; timeout: number; cooldown: number; showNames: boolean };
    drops: { maxTotal: number; maxPerPlayer: number; lifetime: number; removeSpoiled: boolean };
    needs: { enabled: boolean };
    hunger: { enabled: boolean };
    hungerMild: NeedStage;
    hungerSevere: NeedStage;
    thirst: { enabled: boolean };
    thirstMild: NeedStage;
    thirstSevere: NeedStage;
}

export interface SettingsMap {
    foods: Record<string, FoodDef>;
    categories: Record<string, Category>;
    general: GeneralSettings;
}

export interface ItemStatus {
    exists: boolean;
    label?: string;
}

export interface AdminStats {
    foods: number;
    missing: number;
    categories: number;
    drops: number;
    eating: number;
    players: number;
}

export interface AdminData {
    settings: SettingsMap;
    defaults: SettingsMap;
    overridden: Record<Section, boolean>;
    items: Record<string, ItemStatus>;
    inventory: string;
    framework: string;
    stats: AdminStats;
}
