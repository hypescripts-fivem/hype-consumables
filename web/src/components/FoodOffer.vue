<script setup lang="ts">
import { computed, onBeforeUnmount, ref } from 'vue';
import { Gift } from '@lucide/vue';
import { useFoodStore } from '../store';
import FoodItemCard from './FoodItemCard.vue';
import KeyHint from './KeyHint.vue';

const store = useFoodStore();

const elapsed = ref(0);
const timer = setInterval(() => (elapsed.value = (Date.now() - store.offer.receivedAt) / 1000), 200);
onBeforeUnmount(() => clearInterval(timer));

const remaining = computed(() => Math.max(0, 1 - elapsed.value / Math.max(store.offer.timeout, 1)));

const from = computed(() =>
    store.offer.fromName ? store.t('ui.offer_from', store.offer.fromName) : store.t('ui.offer_from_anon', store.offer.from),
);
</script>

<template>
    <div class="panel flex flex-col gap-[0.45rem] overflow-hidden">
        <div class="flex items-center gap-[0.4rem]">
            <Gift class="size-[0.95rem] accent-text" />
            <span class="text-[0.9rem] font-semibold">{{ store.t('ui.offer_title') }}</span>
        </div>
        <p class="text-[0.78rem] text-white/60">{{ from }}</p>

        <FoodItemCard v-if="store.offer.food" :food="store.offer.food" />

        <div class="flex items-center gap-[0.8rem]">
            <KeyHint name="accept" :label="store.t('ui.accept')" />
            <KeyHint name="decline" :label="store.t('ui.decline')" />
        </div>

        <div class="-mx-[0.6rem] -mb-[0.6rem] h-[0.15rem] bg-white/5">
            <div class="bar h-full transition-[width] duration-200 ease-linear" :style="{ width: `${remaining * 100}%` }" />
        </div>
    </div>
</template>
