<script setup lang="ts" generic="T extends string">
import { computed } from 'vue';
import { Tabs } from '@vezironi/veyra-ui';

defineProps<{ label?: string; options: { label: string; value: T }[]; compact?: boolean }>();

const model = defineModel<T>({ required: true });

const value = computed({
    get: () => model.value as string,
    set: (next: string | undefined) => {
        if (next !== undefined) model.value = next as T;
    },
});
</script>

<template>
    <div class="flex min-w-0 flex-col gap-1">
        <span v-if="label" class="truncate text-[11px] font-medium text-text-muted">{{ label }}</span>
        <div v-if="compact" class="inline-flex gap-0.5 self-end rounded-lg border border-border bg-bg-muted p-0.5">
            <button
                v-for="option in options"
                :key="option.value"
                type="button"
                :aria-pressed="model === option.value"
                :class="[
                    'h-6 min-w-8 rounded-md px-2 text-xs font-medium transition-colors',
                    'focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-ring',
                    model === option.value ? 'bg-bg-muted-hover text-text-primary' : 'text-text-faint hover:text-text-primary',
                ]"
                @click="model = option.value"
            >
                {{ option.label }}
            </button>
        </div>
        <Tabs v-else v-model="value" :tabs="options" />
    </div>
</template>
