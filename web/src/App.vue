<script setup lang="ts">
import { onMounted } from 'vue';
import { useFoodStore } from './store';
import { isNative } from './utils';
import { keydownEvent, messageEvent } from './utils/events';
import FoodConsumption from './components/FoodConsumption.vue';
import FoodTransferModal from './components/FoodTransferModal.vue';
import FoodOffer from './components/FoodOffer.vue';
import FoodItemCard from './components/FoodItemCard.vue';
import AdminPanel from './admin/AdminPanel.vue';
import { useAdminStore } from './admin/store';

const store = useFoodStore();
const admin = useAdminStore();

onMounted(() => {
    messageEvent();
    keydownEvent();
});
</script>

<template>
    <div v-if="!isNative" class="preview-bg fixed inset-0" />

    <div class="fixed bottom-[1.4rem] right-[1.4rem] flex w-[17rem] flex-col gap-[0.45rem]">
        <Transition name="slide">
            <FoodOffer v-if="store.offer.visible" :key="store.offer.id" />
        </Transition>
        <Transition name="slide">
            <div v-if="store.inspect.visible && store.inspect.food" class="panel flex flex-col gap-[0.4rem]">
                <span class="text-[0.72rem] font-semibold uppercase tracking-[0.08em] text-white/45">{{ store.t('ui.inspect_title') }}</span>
                <FoodItemCard :food="store.inspect.food" />
            </div>
        </Transition>
        <Transition name="slide">
            <FoodTransferModal v-if="store.transfer.visible" />
        </Transition>
        <Transition name="slide">
            <FoodConsumption v-if="store.consume.visible" />
        </Transition>
    </div>

    <AdminPanel v-if="admin.open" />
</template>
