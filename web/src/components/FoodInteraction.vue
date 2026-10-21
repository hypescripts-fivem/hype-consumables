<script setup lang="ts">
import { computed } from 'vue';
import { useFoodStore } from '../store';
import KeyHint from './KeyHint.vue';

const store = useFoodStore();
const isDrink = computed(() => store.consume.food?.unit === 'ml');
</script>

<template>
    <div class="flex items-center justify-between gap-[0.3rem]" :class="{ 'opacity-50': store.consume.biting }">
        <KeyHint name="bite" :label="store.t(isDrink ? 'ui.sip' : 'ui.bite')" />
        <KeyHint name="give" :label="store.t('ui.give_short')" />
        <KeyHint name="drop" :label="store.t('ui.drop_short')" />
        <KeyHint name="stop" :label="store.t('ui.put_away')" />
    </div>
</template>
