<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch, type Component } from 'vue';
import { CircleAlert, CircleCheck, LayoutDashboard, LogOut, RefreshCw, RotateCcw, ShieldCheck, SlidersHorizontal, Tags, Utensils } from '@lucide/vue';
import { Badge, Button, Separator, Tooltip } from '@vezironi/veyra-ui';
import { useFoodStore } from '../store';
import { useAdminStore } from './store';
import { watchScrollbars } from './scrollbars';
import type { AdminPage, Section } from './types';
import OverviewPage from './pages/OverviewPage.vue';
import FoodsPage from './pages/FoodsPage.vue';
import CategoriesPage from './pages/CategoriesPage.vue';
import GeneralPage from './pages/GeneralPage.vue';

const admin = useAdminStore();
const food = useFoodStore();
const t = (key: string, ...args: (string | number)[]) => food.t(key, ...args);

const nav: { value: AdminPage; icon: Component; section?: Section }[] = [
    { value: 'overview', icon: LayoutDashboard },
    { value: 'foods', icon: Utensils, section: 'foods' },
    { value: 'categories', icon: Tags, section: 'categories' },
    { value: 'general', icon: SlidersHorizontal, section: 'general' },
];

const pages: Record<AdminPage, Component> = {
    overview: OverviewPage,
    foods: FoodsPage,
    categories: CategoriesPage,
    general: GeneralPage,
};

const section = computed(() => nav.find((item) => item.value === admin.page)?.section);
const dirty = computed(() => (section.value ? admin.isDirty(section.value) : false));

const confirmReset = ref(false);
watch(() => admin.page, () => {
    confirmReset.value = false;
    admin.modalOpen = false;
});

async function resetSection() {
    if (!section.value) return;
    if (!confirmReset.value) {
        confirmReset.value = true;
        return;
    }
    confirmReset.value = false;
    await admin.reset(section.value);
}

function onKeydown(event: KeyboardEvent) {
    if (event.key !== 'Escape' || !admin.open) return;
    if (admin.modalOpen) {
        admin.modalOpen = false;
        return;
    }
    admin.close();
}

let previousFontSize = '';
let stopScrollbars: (() => void) | undefined;

onMounted(() => {
    window.addEventListener('keydown', onKeydown);
    stopScrollbars = watchScrollbars();
    previousFontSize = document.documentElement.style.fontSize;
    document.documentElement.style.fontSize = '16px';
});

onBeforeUnmount(() => {
    window.removeEventListener('keydown', onKeydown);
    stopScrollbars?.();
    document.documentElement.style.fontSize = previousFontSize;
});
</script>

<template>
    <div class="admin fixed inset-0 flex items-center justify-center">
        <main class="flex h-225 max-h-[96vh] w-7xl max-w-[98vw] overflow-hidden rounded-[1rem] border border-border bg-bg-base">
            <aside class="flex w-16 shrink-0 flex-col items-center border-r border-border bg-bg-surface">
                <div class="flex h-16 w-full shrink-0 items-center justify-center border-b border-border">
                    <div class="flex size-9 items-center justify-center rounded-lg border border-border bg-bg-muted text-text-primary">
                        <Utensils class="size-4" />
                    </div>
                </div>

                <nav class="flex flex-1 flex-col items-center gap-1.5 py-3">
                    <Tooltip v-for="item in nav" :key="item.value" :content="t(`admin.nav.${item.value}`)" side="right">
                        <button
                            type="button"
                            :aria-label="t(`admin.nav.${item.value}`)"
                            :aria-current="admin.page === item.value ? 'page' : undefined"
                            :class="[
                                'relative flex size-10 items-center justify-center rounded-lg transition-colors',
                                'focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring',
                                admin.page === item.value ? 'bg-bg-muted-hover text-text-primary' : 'text-text-faint hover:bg-bg-muted hover:text-text-primary',
                            ]"
                            @click="admin.page = item.value"
                        >
                            <component :is="item.icon" class="size-4.5" />
                            <span
                                v-if="item.section && admin.dirtySections.includes(item.section)"
                                class="absolute top-1.5 right-1.5 size-2 rounded-full bg-warning ring-2 ring-bg-surface"
                            />
                        </button>
                    </Tooltip>
                </nav>

                <div class="pb-3">
                    <Tooltip :content="t('admin.common.close')" side="right">
                        <button
                            type="button"
                            :aria-label="t('admin.common.close')"
                            class="flex size-10 items-center justify-center rounded-lg text-danger transition-colors hover:bg-danger/10 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring"
                            @click="admin.close()"
                        >
                            <LogOut class="size-4.5" />
                        </button>
                    </Tooltip>
                </div>
            </aside>

            <div class="relative flex min-w-0 flex-1 flex-col">
                <header class="flex h-16 shrink-0 items-center gap-4 border-b border-border px-5">
                    <div class="min-w-0 leading-tight">
                        <h2 class="text-sm font-semibold text-text-primary">{{ t(`admin.nav.${admin.page}`) }}</h2>
                        <p class="truncate text-xs text-text-faint">{{ t(`admin.nav.${admin.page}_desc`) }}</p>
                    </div>

                    <div class="ml-auto flex shrink-0 items-center gap-4">
                        <template v-if="section">
                            <Badge v-if="admin.overridden[section]" variant="outline">{{ t('admin.common.edited_in_game') }}</Badge>
                            <Badge v-else variant="muted">{{ t('admin.common.config_values') }}</Badge>

                            <Button
                                size="sm"
                                :variant="confirmReset ? 'danger' : 'outline'"
                                :disabled="!admin.overridden[section] || admin.saving"
                                @click="resetSection"
                            >
                                <RotateCcw class="size-3.5" />
                                {{ confirmReset ? t('admin.common.confirm_again') : t('admin.common.reset_to_config') }}
                            </Button>
                        </template>

                        <Button variant="outline" size="sm" :disabled="admin.loading" @click="admin.load()">
                            <RefreshCw :class="['size-3.5', { 'animate-spin': admin.loading }]" /> {{ t('admin.common.refresh') }}
                        </Button>

                        <Separator orientation="vertical" class="h-8" />

                        <span class="inline-flex items-center gap-1.5 rounded-full border border-border bg-bg-muted px-2.5 py-1 text-xs font-medium text-text-primary">
                            <ShieldCheck class="size-3.5" />
                            Admin
                        </span>
                    </div>
                </header>

                <section
                    :class="[
                        'min-h-0 flex-1',
                        admin.page === 'foods' && admin.settings ? 'overflow-hidden' : ['overflow-y-auto p-5', dirty ? 'pb-24' : 'pb-5'],
                    ]"
                >
                    <div v-if="!admin.settings" class="flex h-full items-center justify-center text-sm text-text-faint">
                        {{ t('admin.common.loading') }}
                    </div>
                    <component :is="pages[admin.page]" v-else />
                </section>

                <Transition
                    enter-active-class="transition duration-200 ease-out"
                    enter-from-class="translate-y-4 opacity-0"
                    leave-active-class="transition duration-150 ease-in"
                    leave-to-class="translate-y-4 opacity-0"
                >
                    <div v-if="section && dirty" class="absolute inset-x-5 bottom-5 z-10">
                        <div role="status" class="flex w-full items-center justify-between gap-4 rounded-2xl border border-border bg-bg-elevated/60 px-4 py-3 shadow-2xl">
                            <p class="flex items-center gap-2 text-sm text-text-primary">
                                <span class="size-2 shrink-0 rounded-full bg-warning" />
                                {{ t('admin.common.unsaved') }}
                            </p>
                            <div class="flex shrink-0 items-center gap-2">
                                <Button variant="outline" size="sm" :disabled="admin.saving" @click="admin.discard(section)">
                                    {{ t('admin.common.discard') }}
                                </Button>
                                <Button size="sm" :disabled="admin.saving" @click="admin.save(section)">
                                    {{ admin.saving ? t('admin.common.saving') : t('admin.common.save') }}
                                </Button>
                            </div>
                        </div>
                    </div>
                </Transition>

                <Transition
                    enter-active-class="transition duration-200 ease-out"
                    enter-from-class="-translate-y-2 opacity-0"
                    leave-active-class="transition duration-150 ease-in"
                    leave-to-class="-translate-y-2 opacity-0"
                >
                    <div v-if="admin.toast" class="pointer-events-none absolute inset-x-0 top-20 z-20 flex justify-center">
                        <div class="flex max-w-xl items-center gap-2 rounded-xl border border-border bg-bg-elevated px-4 py-2.5 text-sm text-text-primary shadow-2xl">
                            <CircleAlert v-if="admin.toast.kind === 'error'" class="size-4 shrink-0 text-danger" />
                            <CircleCheck v-else class="size-4 shrink-0 text-success" />
                            {{ admin.toast.text }}
                        </div>
                    </div>
                </Transition>
            </div>
        </main>
    </div>
</template>
