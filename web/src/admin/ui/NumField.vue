<script setup lang="ts">
import { computed, ref, watch } from 'vue';
import { Inputs } from '@vezironi/veyra-ui';

const props = withDefaults(
    defineProps<{
        label?: string;
        hint?: string;
        min?: number;
        max?: number;
        step?: number;
        optional?: boolean;
        placeholder?: string | number;
        suffix?: string;
        scale?: number;
    }>(),
    { step: 1, scale: 1 },
);

const model = defineModel<number | undefined>({ required: true });

const toText = (value: number | undefined) => (value === undefined ? '' : String(Math.round((value / props.scale) * 1000) / 1000));
const text = ref(toText(model.value));

watch(model, (value) => {
    if (text.value.trim() === '' ? value !== undefined : Number(text.value) * props.scale !== value) text.value = toText(value);
});

const invalid = computed(() => {
    if (text.value.trim() === '') return !props.optional;
    const number = Number(text.value);
    if (!Number.isFinite(number)) return true;
    if (props.min !== undefined && number < props.min) return true;
    if (props.max !== undefined && number > props.max) return true;
    return false;
});

const rangeText = computed(() => {
    if (props.min !== undefined && props.max !== undefined) return `${props.min} – ${props.max}`;
    return '';
});

function update(value: string | number | undefined) {
    text.value = value === undefined ? '' : String(value);
    if (text.value.trim() === '') {
        if (props.optional) model.value = undefined;
        return;
    }
    const number = Number(text.value);
    if (Number.isFinite(number)) model.value = Math.round(number * props.scale * 1000) / 1000;
}
</script>

<template>
    <label class="flex min-w-0 flex-col gap-1">
        <span v-if="label" class="truncate text-[11px] font-medium text-text-muted">
            {{ label }}<span v-if="suffix" class="text-text-faint"> ({{ suffix }})</span>
        </span>
        <Inputs
            type="number"
            size="sm"
            :min="min"
            :max="max"
            :step="step"
            :placeholder="placeholder !== undefined && placeholder !== '' ? String(placeholder) : undefined"
            :model-value="text"
            :class="{ 'invalid-field': invalid }"
            @update:model-value="update"
        />
        <span v-if="invalid && rangeText" class="text-[10px] leading-snug text-danger">{{ rangeText }}</span>
        <span v-else-if="hint" class="text-[10px] leading-snug text-text-faint">{{ hint }}</span>
    </label>
</template>

<style scoped>
.invalid-field :deep(input),
input.invalid-field {
    border-color: color-mix(in srgb, var(--color-danger) 70%, transparent);
}
</style>
