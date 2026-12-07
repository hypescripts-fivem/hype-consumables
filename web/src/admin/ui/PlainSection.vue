<script setup lang="ts">
import { ref, type Component } from 'vue';
import { ChevronDown } from '@lucide/vue';

const props = withDefaults(defineProps<{ title: string; description?: string; icon?: Component; collapsible?: boolean }>(), { collapsible: true });

const open = ref(true);

function toggle() {
    if (props.collapsible) open.value = !open.value;
}
</script>

<template>
    <section class="flex flex-col gap-4">
        <header :class="['flex items-center gap-2.5 border-b border-border pb-3', { 'border-transparent pb-0': !open }]">
            <button
                type="button"
                :disabled="!collapsible"
                :aria-expanded="collapsible ? open : undefined"
                class="flex min-w-0 flex-1 items-center gap-2.5 rounded-md text-left focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring disabled:cursor-default"
                @click="toggle"
            >
                <component :is="icon" v-if="icon" class="size-4 shrink-0 text-text-muted" />
                <span class="min-w-0 leading-tight">
                    <span class="block truncate text-sm font-semibold text-text-primary">{{ title }}</span>
                    <span v-if="description" class="block truncate text-xs text-text-faint">{{ description }}</span>
                </span>
            </button>

            <div v-if="$slots.actions" class="flex shrink-0 items-center gap-2"><slot name="actions" /></div>

            <button
                v-if="collapsible"
                type="button"
                tabindex="-1"
                aria-hidden="true"
                class="flex size-7 shrink-0 items-center justify-center rounded-md text-text-faint transition-colors hover:bg-bg-muted hover:text-text-primary"
                @click="toggle"
            >
                <ChevronDown :class="['size-4 transition-transform', { '-rotate-90': !open }]" />
            </button>
        </header>

        <div v-show="open" class="flex flex-col gap-4">
            <slot />
        </div>
    </section>
</template>
