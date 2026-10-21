<script setup lang="ts">
import { toRef } from 'vue';
import { CupSoda, Utensils } from '@lucide/vue';
import { useFoodStore } from '../store';
import { useFood } from '../composables/food';
import FoodExpiryBadge from './FoodExpiryBadge.vue';
import type { FoodSummary } from '../store';

const props = defineProps<{ food: FoodSummary }>();
const store = useFoodStore();
const { percent, isDrink, amountText, initialText, bitesText, spoiled } = useFood(toRef(props, 'food'));
</script>

<template>
    <div class="item-card" :class="{ 'is-drink': isDrink, 'is-spoiled': spoiled }">
        <div class="flex items-center gap-[0.45rem]">
            <component :is="isDrink ? CupSoda : Utensils" class="size-[0.95rem] shrink-0 accent-text" />
            <span class="min-w-0 flex-1 truncate text-[0.9rem] font-semibold">{{ food.label }}</span>
            <span class="shrink-0 text-[0.8rem] tabular-nums">
                <b>{{ amountText }}</b><span v-if="initialText" class="text-white/45"> / {{ initialText }}</span>
            </span>
        </div>

        <div v-if="!food.single" class="h-[0.22rem] overflow-hidden rounded-full bg-white/10">
            <div class="bar h-full rounded-full" :style="{ width: `${percent}%` }" />
        </div>

        <div class="flex items-center justify-between gap-[0.5rem] text-[0.75rem]">
            <span class="truncate text-white/55">{{ food.single ? store.t(`ui.category.${food.category}`) : bitesText }}</span>
            <FoodExpiryBadge :food="food" />
        </div>
    </div>
</template>
