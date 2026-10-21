<script setup lang="ts">
import { computed, toRef } from 'vue';
import { Clock, InfinityIcon, Leaf, TriangleAlert } from '@lucide/vue';
import { useFoodStore } from '../store';
import { formatDuration, useFood } from '../composables/food';
import type { FoodSummary } from '../store';

const props = defineProps<{ food: FoodSummary }>();
const store = useFoodStore();
const { secondsLeft, spoiled } = useFood(toRef(props, 'food'));

const HOUR = 3600;

const badge = computed(() => {
    if (spoiled.value) return { tone: 'spoiled', icon: TriangleAlert, text: store.t('ui.expired') };
    if (secondsLeft.value === null) return { tone: 'stable', icon: InfinityIcon, text: store.t('ui.non_perishable') };

    const text = store.t('ui.expires_in', formatDuration(secondsLeft.value, store.t));
    if (secondsLeft.value < 2 * HOUR) return { tone: 'urgent', icon: Clock, text };
    if (secondsLeft.value < 12 * HOUR) return { tone: 'soon', icon: Clock, text };
    return { tone: 'fresh', icon: Leaf, text };
});
</script>

<template>
    <span class="badge" :class="`badge-${badge.tone}`">
        <component :is="badge.icon" class="size-[0.85rem] shrink-0" />
        <span class="truncate">{{ badge.text }}</span>
    </span>
</template>
