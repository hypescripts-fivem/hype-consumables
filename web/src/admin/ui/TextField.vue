<script setup lang="ts">
import { computed } from 'vue';
import { Inputs } from '@vezironi/veyra-ui';

const props = defineProps<{
    label?: string;
    hint?: string;
    placeholder?: string;
    optional?: boolean;
    pattern?: RegExp;
    mono?: boolean;
}>();

const model = defineModel<string | undefined>({ required: true });

const invalid = computed(() => {
    const value = model.value ?? '';
    if (value.trim() === '') return !props.optional;
    return props.pattern ? !props.pattern.test(value) : false;
});

function update(value: string | number | undefined) {
    const text = value === undefined ? '' : String(value);
    model.value = text === '' && props.optional ? undefined : text;
}
</script>

<template>
    <label class="flex min-w-0 flex-col gap-1">
        <span v-if="label" class="truncate text-[11px] font-medium text-text-muted">{{ label }}</span>
        <Inputs
            size="sm"
            :placeholder="placeholder"
            :model-value="model ?? ''"
            :class="{ 'invalid-field': invalid, 'mono-field': mono }"
            @update:model-value="update"
        />
        <span v-if="hint" :class="['text-[10px] leading-snug', invalid ? 'text-danger' : 'text-text-faint']">{{ hint }}</span>
    </label>
</template>

<style scoped>
.invalid-field :deep(input),
input.invalid-field {
    border-color: color-mix(in srgb, var(--color-danger) 70%, transparent);
}

.mono-field :deep(input),
input.mono-field {
    font-family: "JetBrains Mono", ui-monospace, Consolas, monospace;
    font-size: 12px;
}
</style>
