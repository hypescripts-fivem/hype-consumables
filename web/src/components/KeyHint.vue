<script setup lang="ts">
import { computed } from 'vue';
import { useFoodStore } from '../store';
import { keyLabel } from '../utils';
import type { KeyName } from '../store';

const props = defineProps<{ name: KeyName; label: string }>();
const store = useFoodStore();
const key = computed(() => keyLabel(store.keys[props.name]));
</script>

<template>
    <span class="inline-flex items-center gap-[0.3rem] text-[0.78rem] text-white/70">
        <kbd class="kbd">{{ key }}</kbd>{{ label }}
    </span>
</template>
