<script setup lang="ts">
import { toRef } from 'vue';
import { CupSoda, Utensils } from '@lucide/vue';
import { useFoodStore } from '../store';
import { useFood } from '../composables/food';
import FoodExpiryBadge from './FoodExpiryBadge.vue';
import FoodInteraction from './FoodInteraction.vue';

const store = useFoodStore();
const food = toRef(() => store.consume.food);
const { percent, isDrink, amountText, initialText, bitesText, spoiled } = useFood(food);
</script>

<template>
    <div v-if="food" class="panel consume" :class="{ 'is-drink': isDrink, 'is-spoiled': spoiled }">
        <div class="flex items-center gap-[0.5rem]">
            <component :is="isDrink ? CupSoda : Utensils" class="size-[1rem] shrink-0 accent-text" :class="{ 'animate-bite': store.consume.biting }" />
            <span class="min-w-0 flex-1 truncate text-[0.95rem] font-semibold">{{ food.label }}</span>
            <span class="shrink-0 text-[0.85rem] tabular-nums">
                <b>{{ amountText }}</b><span v-if="initialText" class="text-white/45"> / {{ initialText }}</span>
            </span>
        </div>

        <div class="h-[0.25rem] overflow-hidden rounded-full bg-white/10">
            <div class="bar h-full rounded-full transition-[width] duration-500" :style="{ width: `${percent}%` }" />
        </div>

        <div class="flex items-center justify-between gap-[0.5rem] text-[0.78rem]">
            <span class="text-white/60">
                {{ store.consume.biting ? store.t(isDrink ? 'ui.sipping' : 'ui.biting') : bitesText }}
            </span>
            <FoodExpiryBadge :food="food" />
        </div>

        <FoodInteraction />
    </div>
</template>
