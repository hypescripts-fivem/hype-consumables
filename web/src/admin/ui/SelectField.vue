<script setup lang="ts" generic="T extends string | number">
import { computed } from 'vue';
import { SelectMenu } from '@vezironi/veyra-ui';

const props = defineProps<{ label?: string; hint?: string; options: { label: string; value: T }[] }>();

const model = defineModel<T>({ required: true });

const options = computed(() => props.options.map((option) => ({ label: option.label, value: String(option.value) })));

const value = computed({
    get: () => String(model.value),
    set: (next: string | undefined) => {
        const option = props.options.find((entry) => String(entry.value) === next);
        if (option) model.value = option.value;
    },
});
</script>

<template>
    <SelectMenu v-model="value" :options="options" :label="label" :hint="hint" size="sm" />
</template>
