<script setup lang="ts">
import { computed, ref, watch } from 'vue';
import { CircleAlert, CupSoda, Plus, Search, Utensils } from '@lucide/vue';
import { Badge, Button, EmptyState, Inputs } from '@vezironi/veyra-ui';
import { useFoodStore } from '../../store';
import { useAdminStore } from '../store';
import { NAME_PATTERN, animPresets, clone, resolveFood, stableStringify } from '../food';
import type { FoodDef } from '../types';
import SelectField from '../ui/SelectField.vue';
import FoodEditor from './FoodEditor.vue';

const admin = useAdminStore();
const food = useFoodStore();

const foods = computed(() => admin.drafts.foods!);
const saved = computed(() => admin.settings!.foods);

const search = ref('');

const bottomPadding = computed(() => (admin.isDirty('foods') ? 'pb-24' : 'pb-5'));
const newName = ref('');
const template = ref('');

const list = computed(() => {
    const query = search.value.trim().toLowerCase();
    return Object.entries(foods.value)
        .filter(([name, def]) => !query || name.toLowerCase().includes(query) || def.label.toLowerCase().includes(query))
        .map(([name, def]) => ({ name, def, info: resolveFood(def, admin.settings!.categories, admin.settings!.general) }))
        .sort((a, b) => a.def.label.localeCompare(b.def.label));
});

function state(name: string): 'new' | 'changed' | undefined {
    if (!saved.value[name]) return 'new';
    return stableStringify(saved.value[name]) !== stableStringify(foods.value[name]) ? 'changed' : undefined;
}

const removed = computed(() => Object.keys(saved.value).filter((name) => !foods.value[name]));

const selected = computed({
    get: () => (admin.selectedFood && foods.value[admin.selectedFood] ? admin.selectedFood : (list.value[0]?.name ?? null)),
    set: (value) => (admin.selectedFood = value),
});

const nameError = computed(() => {
    const name = newName.value.trim();
    if (!name) return null;
    if (!NAME_PATTERN.test(name)) return food.t('admin.foods.name_invalid');
    if (foods.value[name]) return food.t('admin.foods.name_taken');
    return null;
});

const templates = computed(() => [
    { label: food.t('admin.foods.template_blank'), value: '' },
    ...Object.entries(foods.value)
        .sort((a, b) => a[1].label.localeCompare(b[1].label))
        .map(([name, def]) => ({ label: `${def.label} (${name})`, value: name })),
]);

function blank(name: string): FoodDef {
    const category = Object.keys(admin.settings!.categories).sort()[0] ?? 'fresh_food';
    const eat = animPresets[0];
    return {
        label: name.charAt(0).toUpperCase() + name.slice(1).replace(/_/g, ' '),
        category,
        defaultWeight: 100,
        biteSize: 20,
        hungerPerBite: 5,
        animation: { dict: eat.dict, clip: eat.clip, flag: eat.flag },
    };
}

function add() {
    const name = newName.value.trim();
    if (!name || nameError.value) return;

    const source = template.value && foods.value[template.value];
    const def = source ? clone(source) : blank(name);
    if (source) def.label = `${source.label} (2)`;

    foods.value[name] = def;
    selected.value = name;
    newName.value = '';
    template.value = '';
}

function duplicate(name: string) {
    template.value = name;
    newName.value = `${name}_2`;
}

function remove(name: string) {
    delete foods.value[name];
    if (admin.selectedFood === name) admin.selectedFood = null;
}

watch(() => admin.page, () => (search.value = ''));
</script>

<template>
    <div class="flex h-full gap-4">
        <aside :class="['flex w-64 shrink-0 flex-col gap-2 overflow-y-auto p-5 pr-1', bottomPadding]">
            <form class="flex flex-col gap-2" @submit.prevent="add">
                <div class="flex gap-2">
                    <div class="flex-1"><Inputs v-model="newName" size="sm" :placeholder="food.t('admin.foods.new_placeholder')" /></div>
                    <Button size="sm" variant="secondary" type="submit" :disabled="!newName.trim() || !!nameError"><Plus class="size-4" /></Button>
                </div>
                <SelectField v-model="template" :options="templates" />
                <p v-if="nameError" class="text-[11px] text-danger">{{ nameError }}</p>
                <p v-else class="text-[11px] text-text-faint">{{ food.t('admin.foods.new_hint') }}</p>
            </form>

            <div class="relative">
                <Search class="pointer-events-none absolute top-1/2 left-2.5 z-1 size-3.5 -translate-y-1/2 text-text-faint" />
                <Inputs v-model="search" size="sm" class="search-field" :placeholder="food.t('admin.foods.search')" />
            </div>

            <div class="flex flex-col gap-1">
                <button
                    v-for="row in list"
                    :key="row.name"
                    type="button"
                    :class="[
                        'flex items-center gap-2 rounded-lg border px-2.5 py-1.5 text-left text-xs transition-colors',
                        selected === row.name ? 'border-text-faint bg-bg-muted text-text-primary' : 'border-border bg-bg-surface text-text-muted hover:bg-bg-muted',
                    ]"
                    @click="selected = row.name"
                >
                    <component :is="row.info.unit === 'ml' ? CupSoda : Utensils" class="size-3.5 shrink-0 text-text-faint" />
                    <span class="min-w-0 flex-1 leading-tight">
                        <span class="block truncate font-medium">{{ row.def.label }}</span>
                        <span class="block truncate text-[10px] text-text-faint">
                            {{ row.name }} · {{ row.info.single ? food.t('admin.foods.single_short') : food.t('admin.foods.bites_short', row.info.bites) }}
                        </span>
                    </span>
                    <CircleAlert v-if="admin.items[row.name] && !admin.items[row.name].exists" class="size-3.5 shrink-0 text-danger" />
                    <Badge v-if="state(row.name) === 'new'" variant="success">{{ food.t('admin.foods.new_badge') }}</Badge>
                    <span v-else-if="state(row.name) === 'changed'" class="size-2 shrink-0 rounded-full bg-warning" />
                </button>

                <p v-if="!list.length" class="px-3 py-6 text-center text-xs text-text-faint">{{ food.t('admin.foods.empty') }}</p>

                <p v-if="removed.length" class="mt-2 rounded-lg border border-danger/30 bg-danger/10 px-2.5 py-2 text-[11px] text-danger">
                    {{ food.t('admin.foods.removed', removed.join(', ')) }}
                </p>
            </div>
        </aside>

        <div :class="['min-w-0 flex-1 overflow-y-auto p-5 pl-0', bottomPadding]">
            <FoodEditor
                v-if="selected && foods[selected]"
                :key="selected"
                :name="selected"
                :def="foods[selected]"
                @duplicate="duplicate(selected)"
                @remove="remove(selected)"
            />
            <EmptyState v-else :title="food.t('admin.foods.pick')" :icon="Utensils" />
        </div>
    </div>
</template>

<style scoped>
.search-field :deep(input),
input.search-field {
    padding-left: 2rem;
}
</style>
