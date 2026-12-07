<script setup lang="ts">
import { computed, ref } from 'vue';
import { Plus, Search, Tags } from '@lucide/vue';
import { Badge, Button, EmptyState, Inputs, Modal, Tooltip } from '@vezironi/veyra-ui';
import DeleteButton from '../ui/DeleteButton.vue';
import { useFoodStore } from '../../store';
import { useAdminStore } from '../store';
import { NAME_PATTERN } from '../food';
import PlainSection from '../ui/PlainSection.vue';
import SettingRow from '../ui/SettingRow.vue';
import NumField from '../ui/NumField.vue';
import Segmented from '../ui/Segmented.vue';
import ToggleRow from '../ui/ToggleRow.vue';

const admin = useAdminStore();
const food = useFoodStore();
const t = (key: string, ...args: (string | number)[]) => food.t(key, ...args);

const categories = computed(() => admin.drafts.categories!);
const search = ref('');
const names = computed(() => {
    const query = search.value.trim().toLowerCase();
    return Object.keys(categories.value)
        .filter((name) => !query || name.toLowerCase().includes(query) || label(name).toLowerCase().includes(query))
        .sort();
});

const usage = computed(() => {
    const result: Record<string, string[]> = {};
    const foods = { ...admin.settings!.foods, ...admin.drafts.foods };
    for (const [name, def] of Object.entries(foods)) (result[def.category] ??= []).push(name);
    return result;
});

const label = (name: string) => {
    const key = `ui.category.${name}`;
    const text = t(key);
    return text === key ? name : text;
};

const newName = ref('');
const nameError = computed(() => {
    const name = newName.value.trim();
    if (!name) return null;
    if (!NAME_PATTERN.test(name)) return t('admin.foods.name_invalid');
    if (categories.value[name]) return t('admin.foods.name_taken');
    return null;
});

const creating = computed({
    get: () => admin.modalOpen,
    set: (value: boolean) => (admin.modalOpen = value),
});

function openCreate() {
    newName.value = '';
    creating.value = true;
}

function add() {
    const name = newName.value.trim();
    if (!name || nameError.value) return;
    categories.value[name] = { perishable: true, spoilTime: 48 * 3600, unit: 'g' };
    newName.value = '';
    search.value = '';
    creating.value = false;
}

function setPerishable(name: string, value: boolean) {
    const category = categories.value[name];
    category.perishable = value;
    if (value && !category.spoilTime) category.spoilTime = 48 * 3600;
}
</script>

<template>
    <div class="flex flex-col gap-8">
        <div class="flex items-center gap-2">
            <div class="relative max-w-sm flex-1">
                <Search class="pointer-events-none absolute top-1/2 left-2.5 z-1 size-3.5 -translate-y-1/2 text-text-faint" />
                <Inputs v-model="search" size="sm" class="search-field" :placeholder="t('admin.categories.search')" />
            </div>
            <Button size="sm" variant="primary" class="ml-auto" @click="openCreate">
                <Plus class="size-4" /> {{ t('admin.categories.new') }}
            </Button>
        </div>

        <EmptyState v-if="!names.length" :title="t('admin.categories.no_match')" :icon="Search" />

        <PlainSection v-for="name in names" :key="name" :title="label(name)" :description="name" :icon="Tags">
            <template #actions>
                <Badge variant="muted">{{ t('admin.categories.used_by', usage[name]?.length ?? 0) }}</Badge>
                <Tooltip v-if="usage[name]?.length" :content="t('admin.categories.in_use', usage[name].join(', '))" side="left">
                    <DeleteButton compact disabled />
                </Tooltip>
                <DeleteButton v-else compact @click="delete categories[name]" />
            </template>

            <ToggleRow
                :model-value="categories[name].perishable"
                :label="t('admin.categories.perishable')"
                :hint="t('admin.categories.perishable_hint')"
                @update:model-value="setPerishable(name, $event)"
            />
            <SettingRow
                v-if="categories[name].perishable"
                :label="`${t('admin.categories.spoil_time')} (${t('admin.common.hours_short')})`"
                :hint="t('admin.categories.spoil_time_hint')"
            >
                <NumField v-model="categories[name].spoilTime" class="w-full" :scale="3600" :step="0.5" :min="0.02" :max="8760" />
            </SettingRow>
            <SettingRow :label="t('admin.categories.unit')" :hint="t('admin.categories.unit_hint')">
                <Segmented
                    v-model="categories[name].unit"
                    compact
                    :options="[
                        { label: t('unit.g'), value: 'g' },
                        { label: t('unit.ml'), value: 'ml' },
                    ]"
                />
            </SettingRow>
        </PlainSection>

        <p class="text-[11px] text-text-faint">{{ t('admin.categories.note') }}</p>

        <Modal v-if="creating" :title="t('admin.categories.new')" :icon="Tags" width="26rem" @close="creating = false">
            <form class="flex flex-col gap-1.5" @submit.prevent="add">
                <span class="text-[11px] font-medium text-text-muted">{{ t('admin.categories.name') }}</span>
                <Inputs v-model="newName" size="sm" placeholder="frozen_food" />
                <p v-if="nameError" class="text-[11px] text-danger">{{ nameError }}</p>
                <p v-else class="text-[11px] text-text-faint">{{ t('admin.categories.name_hint') }}</p>
            </form>
            <template #footer>
                <Button size="sm" variant="outline" @click="creating = false">{{ t('admin.common.cancel') }}</Button>
                <Button size="sm" variant="primary" :disabled="!newName.trim() || !!nameError" @click="add">
                    <Plus class="size-4" /> {{ t('admin.foods.add') }}
                </Button>
            </template>
        </Modal>
    </div>
</template>

<style scoped>
.search-field :deep(input),
input.search-field {
    padding-left: 2rem;
}
</style>
