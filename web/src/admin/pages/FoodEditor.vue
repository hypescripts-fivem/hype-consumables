<script setup lang="ts">
import { computed, ref } from 'vue';
import { Apple, Box, Clapperboard, Copy, CopyPlus, Droplet, Gift, Hourglass, PackageCheck, PackageX, Scale } from '@lucide/vue';
import { Badge, Button, Tooltip } from '@vezironi/veyra-ui';
import DeleteButton from '../ui/DeleteButton.vue';
import { useFoodStore } from '../../store';
import { useAdminStore } from '../store';
import { NAME_PATTERN, animPresets, bones, copyText, formatDuration, itemSnippet, resolveFood, setOptional } from '../food';
import type { FoodDef } from '../types';
import PlainSection from '../ui/PlainSection.vue';
import SettingRow from '../ui/SettingRow.vue';
import NumField from '../ui/NumField.vue';
import TextField from '../ui/TextField.vue';
import SelectField from '../ui/SelectField.vue';
import Segmented from '../ui/Segmented.vue';
import ToggleRow from '../ui/ToggleRow.vue';

const props = defineProps<{ name: string; def: FoodDef }>();
defineEmits<{ duplicate: []; remove: [] }>();

const admin = useAdminStore();
const food = useFoodStore();
const t = (key: string, ...args: (string | number)[]) => food.t(key, ...args);

const def = props.def;
const categories = computed(() => admin.settings!.categories);
const info = computed(() => resolveFood(def, categories.value, admin.settings!.general));
const category = computed(() => categories.value[def.category]);
const unit = computed(() => t(`unit.${info.value.unit}`));
const item = computed(() => admin.items[props.name]);
const isSaved = computed(() => !!admin.settings!.foods[props.name]);

const categoryLabel = (name: string) => {
    const key = `ui.category.${name}`;
    const text = t(key);
    return text === key ? name : text;
};

const categoryOptions = computed(() => {
    const options = Object.keys(categories.value).sort().map((name) => ({ label: `${categoryLabel(name)} (${name})`, value: name }));
    if (!categories.value[def.category]) options.unshift({ label: `${def.category} (?)`, value: def.category });
    return options;
});

const unitMode = computed({
    get: () => def.unit ?? 'category',
    set: (value: string) => setOptional(def, 'unit', value === 'category' ? undefined : (value as 'g' | 'ml')),
});


const single = computed({
    get: () => def.defaultWeight === undefined,
    set: (value: boolean) => {
        if (value) {
            delete def.defaultWeight;
            delete def.biteSize;
            delete def.bites;
        } else {
            def.defaultWeight = 100;
            def.biteSize = 20;
        }
    },
});

const biteMode = computed({
    get: () => (def.bites !== undefined ? 'bites' : 'size'),
    set: (value: 'bites' | 'size') => {
        if (value === 'bites') {
            def.bites = info.value.bites;
            delete def.biteSize;
        } else {
            def.biteSize = info.value.biteSize;
            delete def.bites;
        }
    },
});

const biteSegments = computed(() => {
    const { bites, biteSize, lastBite, total } = info.value;
    const shown = Math.min(bites, 40);
    return Array.from({ length: shown }, (_, index) => ({
        width: ((index === bites - 1 ? lastBite : biteSize) / total) * 100,
        last: index === bites - 1 && lastBite !== biteSize,
    }));
});


type Stat = 'hunger' | 'thirst';
type NutritionMode = 'none' | 'bite' | 'use';

function nutrition(stat: Stat) {
    const perBite = `${stat}PerBite` as const;
    const perUse = `${stat}PerUse` as const;

    const mode = computed<NutritionMode>({
        get: () => (def[perBite] !== undefined ? 'bite' : def[perUse] !== undefined ? 'use' : 'none'),
        set: (value) => {
            const total = info.value[stat];
            delete def[perBite];
            delete def[perUse];
            const fallback = 25;
            if (value === 'bite') def[perBite] = Math.round(((total || fallback) * info.value.biteSize) / info.value.total * 100) / 100;
            if (value === 'use') def[perUse] = total || fallback;
        },
    });

    const value = computed<number | undefined>({
        get: () => (mode.value === 'bite' ? def[perBite] : def[perUse]),
        set: (next) => {
            if (next === undefined) return;
            if (mode.value === 'bite') def[perBite] = next;
            else if (mode.value === 'use') def[perUse] = next;
        },
    });

    return { mode, value };
}

const hunger = nutrition('hunger');
const thirst = nutrition('thirst');

const nutritionModes = computed(() => [
    { label: t('admin.foods.nutrition_none'), value: 'none' as NutritionMode },
    { label: info.value.single ? t('admin.foods.nutrition_total') : t('admin.foods.nutrition_bite'), value: 'bite' as NutritionMode },
    { label: t('admin.foods.nutrition_total'), value: 'use' as NutritionMode },
]);


const perishable = computed({
    get: () => (def.perishable === undefined ? 'category' : def.perishable ? 'yes' : 'no'),
    set: (value: string) => setOptional(def, 'perishable', value === 'category' ? undefined : value === 'yes'),
});

const spoiledMode = computed({
    get: () => (def.spoiledItem === undefined ? 'default' : def.spoiledItem === false ? 'none' : 'custom'),
    set: (value: string) => {
        if (value === 'default') delete def.spoiledItem;
        else if (value === 'none') def.spoiledItem = false;
        else def.spoiledItem = 'spoiled_food';
    },
});

const spoiledItem = computed({
    get: () => (typeof def.spoiledItem === 'string' ? def.spoiledItem : ''),
    set: (value: string | undefined) => (def.spoiledItem = value ?? ''),
});


const animPreset = computed({
    get: () => {
        if (!def.animation) return 'none';
        const preset = animPresets.find((entry) => entry.dict === def.animation!.dict && entry.clip === def.animation!.clip);
        return preset?.key ?? 'custom';
    },
    set: (key: string) => {
        if (key === 'none') return delete def.animation;
        const preset = animPresets.find((entry) => entry.key === key);
        if (preset) def.animation = { dict: preset.dict, clip: preset.clip, flag: preset.flag };
        else def.animation = { dict: def.animation?.dict ?? '', clip: def.animation?.clip ?? '', flag: def.animation?.flag ?? 49 };
    },
});

const animOptions = computed(() => [
    { label: t('admin.foods.anim_none'), value: 'none' },
    ...animPresets.map((preset) => ({ label: t(`admin.foods.anim_${preset.key}`), value: preset.key })),
    { label: t('admin.foods.anim_custom'), value: 'custom' },
]);


const hasProp = computed({
    get: () => !!def.prop,
    set: (value: boolean) => {
        if (value) def.prop = { model: 'prop_cs_burger_01', bone: 18905, pos: { x: 0.13, y: 0.05, z: 0.02 }, rot: { x: -50, y: 16, z: 60 } };
        else delete def.prop;
    },
});

const boneOptions = computed(() => {
    const options = bones.map((bone) => ({ label: `${t(`admin.foods.bone_${bone.key}`)} (${bone.value})`, value: bone.value }));
    if (def.prop && !bones.some((bone) => bone.value === def.prop!.bone)) options.push({ label: `${def.prop.bone}`, value: def.prop.bone });
    return options;
});

const optionalNumber = <K extends keyof FoodDef>(key: K) =>
    computed<number | undefined>({
        get: () => def[key] as number | undefined,
        set: (value) => setOptional(def, key, value as FoodDef[K]),
    });

const biteTime = optionalNumber('biteTime');
const spoilTime = optionalNumber('spoilTime');

const optionalText = <K extends 'emptyItem' | 'dropProp'>(key: K) =>
    computed<string | undefined>({
        get: () => def[key],
        set: (value) => setOptional(def, key, value),
    });

const emptyItem = optionalText('emptyItem');
const dropProp = optionalText('dropProp');


const snippet = computed(() => itemSnippet(props.name, def, admin.inventory));
const copied = ref(false);

async function copySnippet() {
    copied.value = await copyText(snippet.value);
    setTimeout(() => (copied.value = false), 2000);
}

const confirmDelete = ref(false);
</script>

<template>
    <div class="flex flex-col gap-8">
        <div class="flex flex-col gap-4">
            <div class="flex items-center gap-3 border-b border-border pb-4">
                <span class="flex size-10 shrink-0 items-center justify-center rounded-lg border border-border bg-bg-muted">
                    <Droplet v-if="info.unit === 'ml'" class="size-4.5 text-info" />
                    <Apple v-else class="size-4.5 text-text-muted" />
                </span>
                <div class="min-w-0 flex-1 leading-tight">
                    <div class="flex items-center gap-2">
                        <h3 class="truncate text-base font-semibold text-text-primary">{{ def.label || name }}</h3>
                        <Badge v-if="!isSaved" variant="success">{{ t('admin.foods.new_badge') }}</Badge>
                        <Badge v-else-if="item?.exists" variant="outline"><PackageCheck class="size-3 text-success" /> {{ t('admin.foods.registered') }}</Badge>
                        <Badge v-else variant="danger"><PackageX class="size-3" /> {{ t('admin.foods.missing') }}</Badge>
                    </div>
                    <p class="mt-0.5 font-mono text-[11px] text-text-faint">{{ name }}</p>
                </div>

                <div class="flex shrink-0 items-center gap-2">
                    <Tooltip :content="t('admin.foods.give_hint')" side="bottom">
                        <Button size="sm" variant="outline" :disabled="!isSaved || !item?.exists" @click="admin.give(name, 1)">
                            <Gift class="size-3.5" /> {{ t('admin.foods.give') }}
                        </Button>
                    </Tooltip>
                    <Button size="sm" variant="outline" @click="$emit('duplicate')">
                        <CopyPlus class="size-3.5" /> {{ t('admin.foods.duplicate') }}
                    </Button>
                    <DeleteButton
                        :label="confirmDelete ? t('admin.common.confirm_again') : t('admin.foods.delete')"
                        @click="confirmDelete ? $emit('remove') : (confirmDelete = true)"
                        @mouseleave="confirmDelete = false"
                    />
                </div>
            </div>

            <div class="grid grid-cols-4 divide-x divide-border">
                <div class="flex flex-col gap-0.5 pr-4">
                    <span class="text-[11px] text-text-faint">{{ t('admin.foods.sum_bites') }}</span>
                    <span class="text-lg font-semibold text-text-primary tabular-nums">
                        {{ info.single ? t('admin.foods.single_short') : t('admin.foods.bites_short', info.bites) }}
                    </span>
                    <span v-if="!info.single" class="text-[11px] text-text-faint">
                        {{ t('admin.foods.sum_bite_size', `${info.biteSize} ${unit}`) }}<template v-if="info.lastBite !== info.biteSize"> · {{ t('admin.foods.sum_last_bite', `${info.lastBite} ${unit}`) }}</template>
                    </span>
                </div>
                <div class="flex flex-col gap-0.5 px-4">
                    <span class="text-[11px] text-text-faint">{{ t('admin.foods.sum_nutrition') }}</span>
                    <span class="text-lg font-semibold tabular-nums">
                        <span class="text-text-primary">+{{ info.hunger }}</span> <span class="text-text-faint">/</span> <span class="text-info">+{{ info.thirst }}</span>
                    </span>
                    <span class="text-[11px] text-text-faint">{{ t('admin.foods.sum_nutrition_hint') }}</span>
                </div>
                <div class="flex flex-col gap-0.5 px-4">
                    <span class="text-[11px] text-text-faint">{{ t('admin.foods.sum_time') }}</span>
                    <span class="text-lg font-semibold text-text-primary tabular-nums">{{ ((info.biteTime * info.bites) / 1000).toFixed(1) }} s</span>
                    <span class="text-[11px] text-text-faint">{{ t('admin.foods.sum_time_hint', (info.biteTime / 1000).toFixed(1)) }}</span>
                </div>
                <div class="flex flex-col gap-0.5 pl-4">
                    <span class="text-[11px] text-text-faint">{{ t('admin.foods.sum_spoils') }}</span>
                    <span class="text-lg font-semibold text-text-primary">{{ info.perishable ? formatDuration(info.spoilTime, t) : t('ui.non_perishable') }}</span>
                    <span class="text-[11px] text-text-faint">{{ categoryLabel(def.category) }}</span>
                </div>
            </div>
        </div>

        <PlainSection :title="t('admin.foods.basics')" :description="t('admin.foods.basics_desc')" :icon="Box">
            <SettingRow wide :label="t('admin.foods.label')" :hint="t('admin.foods.label_hint')">
                <TextField v-model="def.label" class="w-full" />
            </SettingRow>
            <SettingRow wide :label="t('admin.foods.category')" :hint="t('admin.foods.category_hint')">
                <SelectField v-model="def.category" class="w-full" :options="categoryOptions" />
            </SettingRow>
            <SettingRow :label="t('admin.foods.unit')" :hint="t('admin.foods.unit_desc', category ? t(`unit.${category.unit}`) : '?')">
                <Segmented
                    v-model="unitMode"
                    compact
                    :options="[
                        { label: t('admin.foods.unit_auto'), value: 'category' },
                        { label: t('unit.g'), value: 'g' },
                        { label: t('unit.ml'), value: 'ml' },
                    ]"
                />
            </SettingRow>
        </PlainSection>

        <PlainSection :title="t('admin.foods.portion')" :description="t('admin.foods.portion_desc')" :icon="Scale">
            <ToggleRow v-model="single" :label="t('admin.foods.single')" :hint="t('admin.foods.single_hint')" />

            <template v-if="!single">
                <SettingRow :label="`${t('admin.foods.amount')} (${unit})`" :hint="t('admin.foods.amount_hint')">
                    <NumField v-model="def.defaultWeight" class="w-full" :min="1" :max="100000" />
                </SettingRow>
                <SettingRow :label="t('admin.foods.bite_mode')" :hint="t('admin.foods.bite_mode_desc')">
                    <Segmented
                        v-model="biteMode"
                        compact
                        :options="[
                            { label: t('admin.foods.bite_mode_size'), value: 'size' },
                            { label: t('admin.foods.bite_mode_count'), value: 'bites' },
                        ]"
                    />
                </SettingRow>
                <SettingRow v-if="biteMode === 'size'" :label="`${t('admin.foods.bite_size')} (${unit})`" :hint="t('admin.foods.bite_size_hint')">
                    <NumField v-model="def.biteSize" class="w-full" :min="1" :max="def.defaultWeight" />
                </SettingRow>
                <SettingRow v-else :label="t('admin.foods.bites')" :hint="t('admin.foods.bites_hint')">
                    <NumField v-model="def.bites" class="w-full" :min="1" :max="1000" />
                </SettingRow>
            </template>

            <SettingRow :label="`${t(single ? 'admin.foods.use_time' : 'admin.foods.bite_time')} (ms)`" :hint="t('admin.foods.bite_time_hint')">
                <NumField
                    v-model="biteTime"
                    class="w-full"
                    optional
                    :min="250"
                    :max="60000"
                    :step="100"
                    :placeholder="admin.settings!.general.consume.biteTime"
                />
            </SettingRow>

            <div v-if="!single" class="flex flex-col gap-1.5">
                <div class="flex h-2 gap-0.5 overflow-hidden rounded-full">
                    <div
                        v-for="(segment, index) in biteSegments"
                        :key="index"
                        :class="['h-full first:rounded-l-full last:rounded-r-full', segment.last ? 'bg-text-faint' : info.unit === 'ml' ? 'bg-info' : 'bg-text-muted']"
                        :style="{ width: `${segment.width}%` }"
                    />
                </div>
                <p class="text-[11px] text-text-faint">
                    {{ t('admin.foods.bite_preview', info.total, unit, info.bites, info.biteSize) }}
                </p>
            </div>
        </PlainSection>

        <PlainSection :title="t('admin.foods.nutrition')" :description="t('admin.foods.nutrition_desc')" :icon="Apple">
            <template v-for="entry in [{ stat: 'hunger', ref: hunger }, { stat: 'thirst', ref: thirst }]" :key="entry.stat">
                <SettingRow :label="t(`admin.foods.${entry.stat}`)" :hint="t(`admin.foods.${entry.stat}_desc`)">
                    <Segmented
                        v-model="entry.ref.mode.value"
                        compact
                        :options="nutritionModes.filter((mode) => !(info.single && mode.value === 'bite'))"
                    />
                </SettingRow>
                <SettingRow
                    v-if="entry.ref.mode.value !== 'none'"
                    :label="t(entry.ref.mode.value === 'bite' ? 'admin.foods.value_per_bite' : 'admin.foods.value_total', t(`admin.foods.${entry.stat}`))"
                    :hint="entry.ref.mode.value === 'bite' ? t('admin.foods.per_bite_hint', info[entry.stat as 'hunger' | 'thirst']) : t('admin.foods.per_use_hint')"
                >
                    <NumField v-model="entry.ref.value.value" class="w-full" :min="0" :max="100" :step="0.5" />
                </SettingRow>
            </template>
        </PlainSection>

        <PlainSection :title="t('admin.foods.spoilage')" :description="t('admin.foods.spoilage_desc')" :icon="Hourglass">
            <SettingRow :label="t('admin.foods.perishable')" :hint="t('admin.foods.perishable_desc', category?.perishable ? t('admin.common.yes') : t('admin.common.no'))">
                <Segmented
                    v-model="perishable"
                    compact
                    :options="[
                        { label: t('admin.foods.unit_auto'), value: 'category' },
                        { label: t('admin.foods.perishable_yes'), value: 'yes' },
                        { label: t('admin.foods.perishable_no'), value: 'no' },
                    ]"
                />
            </SettingRow>
            <SettingRow :label="`${t('admin.foods.spoil_time')} (${t('admin.common.hours_short')})`" :hint="t('admin.foods.spoil_time_hint')">
                <NumField
                    v-model="spoilTime"
                    class="w-full"
                    optional
                    :scale="3600"
                    :step="0.5"
                    :min="0.02"
                    :max="8760"
                    :placeholder="category?.spoilTime ? category.spoilTime / 3600 : ''"
                />
            </SettingRow>
            <SettingRow wide :label="t('admin.foods.spoiled_item')" :hint="t('admin.foods.spoiled_item_desc')">
                <SelectField
                    v-model="spoiledMode"
                    class="w-full"
                    :options="[
                        { label: t('admin.foods.spoiled_default'), value: 'default' },
                        { label: t('admin.foods.spoiled_none'), value: 'none' },
                        { label: t('admin.foods.spoiled_custom'), value: 'custom' },
                    ]"
                />
            </SettingRow>
            <SettingRow v-if="spoiledMode === 'custom'" wide :label="t('admin.foods.spoiled_item_name')" :hint="t('admin.foods.spoiled_item_name_desc')">
                <TextField v-model="spoiledItem" class="w-full" mono :pattern="NAME_PATTERN" />
            </SettingRow>
            <SettingRow wide :label="t('admin.foods.empty_item')" :hint="t('admin.foods.empty_item_hint')">
                <TextField v-model="emptyItem" class="w-full" optional mono :pattern="NAME_PATTERN" placeholder="empty_bottle" />
            </SettingRow>
        </PlainSection>

        <PlainSection :title="t('admin.foods.visual')" :description="t('admin.foods.visual_desc')" :icon="Clapperboard">
            <SettingRow wide :label="t('admin.foods.animation')" :hint="t('admin.foods.animation_desc')">
                <SelectField v-model="animPreset" class="w-full" :options="animOptions" />
            </SettingRow>
            <template v-if="def.animation">
                <SettingRow wide :label="t('admin.foods.anim_dict')" :hint="t('admin.foods.anim_dict_desc')">
                    <TextField v-model="def.animation.dict" class="w-full" mono />
                </SettingRow>
                <SettingRow wide :label="t('admin.foods.anim_clip')" :hint="t('admin.foods.anim_clip_desc')">
                    <TextField v-model="def.animation.clip" class="w-full" mono />
                </SettingRow>
                <SettingRow :label="t('admin.foods.anim_flag')" :hint="t('admin.foods.anim_flag_hint')">
                    <NumField v-model="def.animation.flag" class="w-full" :min="0" :max="1048576" />
                </SettingRow>
            </template>

            <ToggleRow v-model="hasProp" :label="t('admin.foods.prop')" :hint="t('admin.foods.prop_hint')" />

            <template v-if="def.prop">
                <SettingRow wide :label="t('admin.foods.prop_model')" :hint="t('admin.foods.prop_model_desc')">
                    <TextField v-model="def.prop.model" class="w-full" mono />
                </SettingRow>
                <SettingRow wide :label="t('admin.foods.prop_bone')" :hint="t('admin.foods.prop_bone_desc')">
                    <div class="grid w-full grid-cols-[1fr_6rem] gap-2">
                        <SelectField v-model="def.prop.bone" :options="boneOptions" />
                        <NumField v-model="def.prop.bone" :min="0" :max="100000" />
                    </div>
                </SettingRow>
                <SettingRow wide :label="t('admin.foods.prop_pos')" :hint="t('admin.foods.prop_pos_desc')">
                    <div class="grid w-full grid-cols-3 gap-2">
                        <NumField v-for="axis in ['x', 'y', 'z'] as const" :key="`pos-${axis}`" v-model="def.prop.pos[axis]" :placeholder="axis.toUpperCase()" :step="0.01" :min="-10" :max="10" />
                    </div>
                </SettingRow>
                <SettingRow wide :label="t('admin.foods.prop_rot')" :hint="t('admin.foods.prop_rot_desc')">
                    <div class="grid w-full grid-cols-3 gap-2">
                        <NumField v-for="axis in ['x', 'y', 'z'] as const" :key="`rot-${axis}`" v-model="def.prop.rot[axis]" :placeholder="axis.toUpperCase()" :step="1" :min="-720" :max="720" />
                    </div>
                </SettingRow>
            </template>

            <SettingRow wide :label="t('admin.foods.drop_prop')" :hint="t('admin.foods.drop_prop_hint')">
                <TextField
                    v-model="dropProp"
                    class="w-full"
                    optional
                    mono
                    :placeholder="def.prop ? def.prop.model : t('admin.foods.drop_prop_fallback')"
                />
            </SettingRow>
        </PlainSection>

        <PlainSection
            v-if="!isSaved || !item?.exists"
            :title="t('admin.foods.inventory')"
            :description="t('admin.foods.inventory_desc', admin.inventory)"
            :icon="PackageX"
        >
            <template #actions>
                <Button size="sm" variant="outline" @click="copySnippet">
                    <Copy class="size-3.5" /> {{ copied ? t('admin.foods.copied') : t('admin.foods.copy') }}
                </Button>
            </template>
            <pre class="overflow-x-auto rounded-xl border border-border bg-bg-inset p-3.5 font-mono text-[11px] leading-relaxed text-text-muted select-text">{{ snippet }}</pre>
            <p class="text-[11px] text-text-faint">{{ t(admin.inventory === 'ox_inventory' ? 'admin.foods.inventory_ox_hint' : 'admin.foods.inventory_qb_hint') }}</p>
        </PlainSection>
    </div>
</template>
