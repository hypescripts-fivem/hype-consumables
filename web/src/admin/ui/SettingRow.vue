<script setup lang="ts">
defineProps<{ label: string; hint?: string; wide?: boolean }>();
</script>

<template>
    <div class="flex items-center justify-between gap-4">
        <div class="min-w-0">
            <p class="text-sm font-medium text-text-primary">{{ label }}</p>
            <p v-if="hint" class="text-xs text-text-faint">{{ hint }}</p>
        </div>
        <div :class="['flex shrink-0 justify-end', wide ? 'w-80' : 'w-48']">
            <slot />
        </div>
    </div>
</template>
