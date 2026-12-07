<script setup lang="ts">
import { computed, type Component } from 'vue';
import { CupSoda, Hand, MapPin, PackageX, Tags, TriangleAlert, Users, Utensils } from '@lucide/vue';
import { EmptyState, StatCard } from '@vezironi/veyra-ui';
import { useFoodStore } from '../../store';
import { useAdminStore } from '../store';
import { formatDuration, resolveFood } from '../food';

const admin = useAdminStore();
const food = useFoodStore();
const t = (key: string, ...args: (string | number)[]) => food.t(key, ...args);

const tiles = computed<{ key: string; value: number; icon: Component; suffix?: string }[]>(() => [
    { key: 'foods', value: admin.stats.foods, icon: Utensils },
    { key: 'missing', value: admin.stats.missing, icon: PackageX },
    { key: 'categories', value: admin.stats.categories, icon: Tags },
    { key: 'drops', value: admin.stats.drops, icon: MapPin },
    { key: 'eating', value: admin.stats.eating, icon: Hand, suffix: `/ ${admin.stats.players}` },
    { key: 'players', value: admin.stats.players, icon: Users },
]);

const rows = computed(() => {
    const settings = admin.settings!;
    return Object.entries(settings.foods)
        .map(([name, def]) => ({ name, def, info: resolveFood(def, settings.categories, settings.general), item: admin.items[name] }))
        .sort((a, b) => a.def.label.localeCompare(b.def.label));
});

const missing = computed(() => rows.value.filter((row) => row.item && !row.item.exists));

const unitText = (unit: string) => t(`unit.${unit}`);
const categoryLabel = (name: string) => {
    const key = `ui.category.${name}`;
    const text = t(key);
    return text === key ? name : text;
};

function openFood(name: string) {
    admin.selectedFood = name;
    admin.page = 'foods';
}
</script>

<template>
    <div class="flex flex-col gap-4">
        <div class="grid grid-cols-6 gap-3">
            <StatCard v-for="tile in tiles" :key="tile.key" :icon="tile.icon" :label="t(`admin.overview.${tile.key}`)" :value="tile.value" :suffix="tile.suffix" />
        </div>

        <section v-if="missing.length" class="flex flex-col gap-3 rounded-2xl border border-danger/30 bg-bg-surface p-4">
            <header class="flex items-center gap-2">
                <h3 class="flex items-center gap-2 text-sm font-semibold text-text-primary">
                    <TriangleAlert class="size-4 text-danger" /> {{ t('admin.overview.missing_title') }}
                </h3>
                <span class="text-xs text-text-faint">{{ t('admin.overview.missing_desc', admin.inventory) }}</span>
            </header>
            <div class="flex flex-wrap gap-2">
                <button
                    v-for="row in missing"
                    :key="row.name"
                    type="button"
                    class="rounded-lg border border-danger/30 bg-danger/10 px-2.5 py-1 font-mono text-xs text-danger transition-colors hover:bg-danger/20"
                    @click="openFood(row.name)"
                >
                    {{ row.name }}
                </button>
            </div>
        </section>

        <section class="flex flex-col gap-3 rounded-2xl border border-border bg-bg-surface p-4">
            <header class="flex items-center gap-2">
                <h3 class="flex items-center gap-2 text-sm font-semibold text-text-primary">
                    <Utensils class="size-4 text-text-muted" /> {{ t('admin.overview.table_title') }}
                </h3>
                <span class="text-xs text-text-faint">{{ t('admin.overview.table_desc') }}</span>
            </header>

            <EmptyState v-if="!rows.length" :title="t('admin.foods.empty')" :icon="Utensils" />

            <table v-else class="w-full text-left text-xs">
                <thead class="text-[11px] text-text-faint">
                    <tr class="border-b border-border">
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_food') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_category') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_amount') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_bites') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_hunger') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_thirst') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_spoils') }}</th>
                        <th class="pb-2 font-medium">{{ t('admin.overview.col_inventory') }}</th>
                    </tr>
                </thead>
                <tbody>
                    <tr
                        v-for="row in rows"
                        :key="row.name"
                        class="cursor-pointer border-b border-border/60 transition-colors last:border-0 hover:bg-bg-muted"
                        @click="openFood(row.name)"
                    >
                        <td class="py-2">
                            <div class="flex items-center gap-2">
                                <span class="flex size-7 items-center justify-center rounded-lg border border-border bg-bg-muted">
                                    <component :is="row.info.unit === 'ml' ? CupSoda : Utensils" class="size-3.5 text-text-muted" />
                                </span>
                                <div class="min-w-0 leading-tight">
                                    <p class="truncate text-sm font-medium text-text-primary">{{ row.def.label }}</p>
                                    <p class="truncate font-mono text-[10px] text-text-faint">{{ row.name }}</p>
                                </div>
                            </div>
                        </td>
                        <td class="py-2 text-text-muted">{{ categoryLabel(row.def.category) }}</td>
                        <td class="py-2 tabular-nums text-text-primary">
                            {{ row.info.single ? unitText('portion') : `${row.info.total} ${unitText(row.info.unit)}` }}
                        </td>
                        <td class="py-2 tabular-nums text-text-primary">
                            <template v-if="row.info.single">1</template>
                            <template v-else>{{ row.info.bites }} <span class="text-text-faint">× {{ row.info.biteSize }} {{ unitText(row.info.unit) }}</span></template>
                        </td>
                        <td :class="['py-2 tabular-nums', row.info.hunger ? 'text-text-primary' : 'text-text-faint']">+{{ row.info.hunger }}</td>
                        <td :class="['py-2 tabular-nums', row.info.thirst ? 'text-info' : 'text-text-faint']">+{{ row.info.thirst }}</td>
                        <td class="py-2 text-text-muted">{{ row.info.perishable ? formatDuration(row.info.spoilTime, t) : t('ui.non_perishable') }}</td>
                        <td class="py-2">
                            <span v-if="row.item?.exists" class="inline-flex items-center gap-1 text-success"><span class="size-1.5 rounded-full bg-success" /> {{ t('admin.foods.registered') }}</span>
                            <span v-else class="inline-flex items-center gap-1 text-danger"><span class="size-1.5 rounded-full bg-danger" /> {{ t('admin.foods.missing') }}</span>
                        </td>
                    </tr>
                </tbody>
            </table>
        </section>
    </div>
</template>
