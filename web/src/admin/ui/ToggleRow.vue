<script setup lang="ts">
import { Switch } from '@vezironi/veyra-ui';

defineProps<{ label: string; hint?: string }>();

const model = defineModel<boolean>({ required: true });
</script>

<template>
    <div class="flex items-center justify-between gap-4">
        <div class="min-w-0">
            <p class="text-sm font-medium text-text-primary">{{ label }}</p>
            <p v-if="hint" class="text-xs text-text-faint">{{ hint }}</p>
        </div>
        <div class="shrink-0">
            <Switch v-model="model" />
        </div>
    </div>
</template>
