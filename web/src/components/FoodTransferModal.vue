<script setup lang="ts">
import { Gift, User } from '@lucide/vue';
import { useFoodStore } from '../store';
import FoodItemCard from './FoodItemCard.vue';
import KeyHint from './KeyHint.vue';

const store = useFoodStore();
</script>

<template>
    <div class="panel flex flex-col gap-[0.5rem]">
        <div class="flex items-center gap-[0.4rem]">
            <Gift class="size-[0.95rem] accent-text" />
            <span class="text-[0.92rem] font-semibold">{{ store.t('ui.transfer_title') }}</span>
        </div>

        <FoodItemCard v-if="store.transfer.food" :food="store.transfer.food" />

        <div class="flex max-h-[9rem] flex-col gap-[0.2rem] overflow-hidden">
            <div
                v-for="player in store.transfer.players"
                :key="player.id"
                class="candidate"
                :class="{ selected: store.transfer.selected === player.id }"
            >
                <User class="size-[0.8rem] shrink-0 text-white/55" />
                <span class="truncate">{{ player.name ?? store.t('ui.player', player.id) }}</span>
                <span v-if="player.name" class="text-white/40">#{{ player.id }}</span>
                <span class="ml-auto text-white/45">{{ store.t('ui.meters', player.distance) }}</span>
            </div>
        </div>

        <div class="flex items-center justify-between">
            <KeyHint v-if="store.transfer.players.length > 1" name="give" :label="store.t('ui.next')" />
            <KeyHint name="accept" :label="store.t('ui.send')" />
            <KeyHint name="decline" :label="store.t('ui.cancel')" />
        </div>
    </div>
</template>
