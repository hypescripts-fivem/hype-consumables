<template>
    <button
        type="button"
        :aria-label="label ?? 'Delete'"
        :title="label ? undefined : 'Delete'"
        :class="[
            'inline-flex shrink-0 items-center justify-center gap-1.5 rounded-md bg-danger/10 text-xs font-medium text-danger transition-colors',
            'hover:bg-danger/20 active:bg-danger/25 disabled:pointer-events-none disabled:opacity-50',
            'focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-danger',
            compact ? (label ? 'h-6 px-2' : 'size-6') : label ? 'h-8 px-3' : 'size-8',
        ]"
    >
        <Trash2 v-if="icon" :class="compact ? 'size-3' : 'size-3.5'" />
        <span v-if="label">{{ label }}</span>
    </button>
</template>

<script setup lang="ts">
import { Trash2 } from "@lucide/vue";

withDefaults(defineProps<{ label?: string; icon?: boolean; compact?: boolean }>(), { label: undefined, icon: true, compact: false });
</script>
