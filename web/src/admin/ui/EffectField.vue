<script setup lang="ts">
import { computed, ref, watch } from 'vue';
import { useFoodStore } from '../../store';
import { EFFECT_PATTERN, effectPresets, type EffectKind } from '../effects';
import SelectField from './SelectField.vue';
import TextField from './TextField.vue';

const props = defineProps<{ kind: EffectKind; label: string; hint?: string }>();

const model = defineModel<string>({ required: true });

const food = useFoodStore();
const t = (key: string) => food.t(key);

const NONE = '';
const CUSTOM = '__custom__';

const isPreset = (value: string) => value === NONE || effectPresets[props.kind].some((preset) => preset.value === value);

const custom = ref(!isPreset(model.value ?? ''));
watch(model, (value) => {
    if (!isPreset(value ?? '')) custom.value = true;
});

const options = computed(() => [
    { label: t('admin.general.effect_none'), value: NONE },
    ...effectPresets[props.kind],
    { label: t('admin.general.effect_custom'), value: CUSTOM },
]);

const selected = computed({
    get: () => (custom.value ? CUSTOM : model.value ?? NONE),
    set: (value: string) => {
        custom.value = value === CUSTOM;
        if (!custom.value) model.value = value;
    },
});

const customText = computed({
    get: () => model.value || undefined,
    set: (value: string | undefined) => (model.value = value ?? ''),
});
</script>

<template>
    <div class="flex min-w-0 flex-col gap-1.5">
        <SelectField v-model="selected" :options="options" :label="label" :hint="custom ? undefined : hint" />
        <TextField v-if="custom" v-model="customText" optional mono :pattern="EFFECT_PATTERN" :hint="t('admin.general.effect_custom_hint')" />
    </div>
</template>
