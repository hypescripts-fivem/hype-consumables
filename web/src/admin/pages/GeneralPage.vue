<script setup lang="ts">
import { computed } from 'vue';
import { Handshake, Hourglass, MapPin, Utensils } from '@lucide/vue';
import { useFoodStore } from '../../store';
import { useAdminStore } from '../store';
import { NAME_PATTERN } from '../food';
import PlainSection from '../ui/PlainSection.vue';
import NumField from '../ui/NumField.vue';
import TextField from '../ui/TextField.vue';
import ToggleRow from '../ui/ToggleRow.vue';

const admin = useAdminStore();
const food = useFoodStore();
const t = (key: string, ...args: (string | number)[]) => food.t(key, ...args);

const general = computed(() => admin.drafts.general!);

const spoiledItem = computed({
    get: () => (typeof general.value.spoilage.spoiledItem === 'string' ? general.value.spoilage.spoiledItem : undefined),
    set: (value: string | undefined) => (general.value.spoilage.spoiledItem = value ?? false),
});
</script>

<template>
    <div class="flex flex-col gap-8">
        <PlainSection :title="t('admin.general.consume')" :description="t('admin.general.consume_desc')" :icon="Utensils">
            <div class="grid grid-cols-4 gap-3">
                <NumField v-model="general.consume.biteTime" :label="t('admin.general.bite_time')" suffix="ms" :min="250" :max="60000" :step="100" :hint="t('admin.general.bite_time_hint')" />
                <NumField v-model="general.consume.minBiteRatio" :label="t('admin.general.min_bite_ratio')" :min="0" :max="1" :step="0.05" :hint="t('admin.general.min_bite_ratio_hint')" />
            </div>
            <ToggleRow v-model="general.consume.biteOnStart" :label="t('admin.general.bite_on_start')" :hint="t('admin.general.bite_on_start_hint')" />
            <ToggleRow v-model="general.consume.allowInVehicle" :label="t('admin.general.allow_in_vehicle')" />
            <ToggleRow v-model="general.consume.allowSprint" :label="t('admin.general.allow_sprint')" />
            <ToggleRow v-model="general.consume.cancelOnRagdoll" :label="t('admin.general.cancel_on_ragdoll')" :hint="t('admin.general.cancel_on_ragdoll_hint')" />
        </PlainSection>

        <PlainSection :title="t('admin.general.spoilage')" :description="t('admin.general.spoilage_desc')" :icon="Hourglass">
            <div class="grid grid-cols-4 gap-3">
                <NumField v-model="general.spoilage.nutritionMultiplier" :label="t('admin.general.nutrition_multiplier')" :min="0" :max="5" :step="0.05" :hint="t('admin.general.nutrition_multiplier_hint')" />
                <NumField v-model="general.spoilage.healthLossPerBite" :label="t('admin.general.health_loss')" :min="0" :max="100" :hint="t('admin.general.health_loss_hint')" />
                <NumField v-model="general.spoilage.checkInterval" :label="t('admin.general.check_interval')" :suffix="t('admin.common.seconds_short')" :min="30" :max="86400" :hint="t('admin.general.check_interval_hint')" />
                <TextField
                    v-model="spoiledItem"
                    optional
                    mono
                    :pattern="NAME_PATTERN"
                    :label="t('admin.general.spoiled_item')"
                    placeholder="spoiled_food"
                    :hint="t('admin.general.spoiled_item_hint')"
                />
            </div>
            <ToggleRow v-model="general.spoilage.allowConsume" :label="t('admin.general.allow_consume')" :hint="t('admin.general.allow_consume_hint')" />
            <ToggleRow v-model="general.spoilage.labelSuffix" :label="t('admin.general.label_suffix')" :hint="t('admin.general.label_suffix_hint')" />
        </PlainSection>

        <PlainSection :title="t('admin.general.transfer')" :description="t('admin.general.transfer_desc')" :icon="Handshake">
            <div class="grid grid-cols-4 gap-3">
                <NumField v-model="general.transfer.distance" :label="t('admin.general.distance')" suffix="m" :min="0.5" :max="50" :step="0.5" />
                <NumField v-model="general.transfer.timeout" :label="t('admin.general.timeout')" :suffix="t('admin.common.seconds_short')" :min="5" :max="300" />
                <NumField v-model="general.transfer.cooldown" :label="t('admin.general.cooldown')" :suffix="t('admin.common.seconds_short')" :min="0" :max="300" />
            </div>
            <ToggleRow v-model="general.transfer.showNames" :label="t('admin.general.show_names')" :hint="t('admin.general.show_names_hint')" />
        </PlainSection>

        <PlainSection :title="t('admin.general.drops')" :description="t('admin.general.drops_desc')" :icon="MapPin">
            <div class="grid grid-cols-4 gap-3">
                <NumField v-model="general.drops.maxTotal" :label="t('admin.general.max_total')" :min="0" :max="10000" />
                <NumField v-model="general.drops.maxPerPlayer" :label="t('admin.general.max_per_player')" :min="0" :max="100" />
                <NumField
                    v-model="general.drops.lifetime"
                    :label="t('admin.general.lifetime')"
                    :suffix="t('admin.common.minutes_short')"
                    :scale="60"
                    :min="0"
                    :max="43200"
                    :hint="t('admin.general.lifetime_hint')"
                />
            </div>
            <ToggleRow v-model="general.drops.removeSpoiled" :label="t('admin.general.remove_spoiled')" />
            <p class="text-[11px] text-text-faint">{{ t('admin.general.restart_note') }}</p>
        </PlainSection>
    </div>
</template>
