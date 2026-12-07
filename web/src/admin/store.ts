import { defineStore } from 'pinia';
import { computed, ref } from 'vue';
import { FetchNUI, isNative } from '../utils';
import { useFoodStore } from '../store';
import { clone, stableStringify } from './food';
import { mockData } from './mock';
import { sections, type AdminData, type AdminPage, type AdminStats, type ItemStatus, type Section, type SettingsMap } from './types';

const emptyStats = (): AdminStats => ({ foods: 0, missing: 0, categories: 0, drops: 0, eating: 0, players: 0 });

export const useAdminStore = defineStore('admin', () => {
    const open = ref(false);
    const page = ref<AdminPage>('overview');
    const selectedFood = ref<string | null>(null);
    const modalOpen = ref(false);
    const loading = ref(false);
    const saving = ref(false);

    const settings = ref<SettingsMap | null>(null);
    const defaults = ref<SettingsMap | null>(null);
    const drafts = ref<Partial<SettingsMap>>({});
    const overridden = ref<Record<Section, boolean>>({ foods: false, categories: false, general: false });
    const items = ref<Record<string, ItemStatus>>({});
    const inventory = ref('ox_inventory');
    const framework = ref('');
    const stats = ref<AdminStats>(emptyStats());
    const toast = ref<{ text: string; kind: 'success' | 'error' } | null>(null);
    let toastTimer: ReturnType<typeof setTimeout> | undefined;

    const t = (key: string, ...args: (string | number)[]) => useFoodStore().t(key, ...args);

    function isDirty(section: Section): boolean {
        const draft = drafts.value[section];
        return draft !== undefined && settings.value !== null && stableStringify(draft) !== stableStringify(settings.value[section]);
    }

    const dirtySections = computed(() => sections.filter(isDirty));

    function notify(text: string, kind: 'success' | 'error' = 'success') {
        toast.value = { text, kind };
        clearTimeout(toastTimer);
        toastTimer = setTimeout(() => (toast.value = null), 3500);
    }

    function errorText(code?: string): string {
        if (!code) return t('admin.error.generic');
        if (code.startsWith('invalid:')) return t('admin.error.invalid', code.slice(8));
        const key = `admin.error.${code}`;
        const text = t(key);
        return text === key ? code : text;
    }

    async function load(resetDrafts: Section[] = []) {
        loading.value = true;
        const response = await FetchNUI<AdminData>('nui/admin:data', {}, mockData());
        loading.value = false;

        if (!response.success || !response.data) {
            notify(errorText(response.error), 'error');
            return;
        }

        const data = response.data;
        const keep = new Set(sections.filter((section) => isDirty(section) && !resetDrafts.includes(section)));

        settings.value = data.settings;
        defaults.value = data.defaults;
        overridden.value = { ...{ foods: false, categories: false, general: false }, ...data.overridden };
        items.value = data.items ?? {};
        inventory.value = data.inventory ?? 'ox_inventory';
        framework.value = data.framework ?? '';
        stats.value = { ...emptyStats(), ...(data.stats ?? {}) };

        for (const section of ['foods', 'categories'] as const) {
            if (Array.isArray(settings.value[section])) (settings.value as any)[section] = {};
            if (Array.isArray(defaults.value[section])) (defaults.value as any)[section] = {};
        }

        const next: Partial<SettingsMap> = {};
        for (const section of sections) {
            next[section] = keep.has(section) ? drafts.value[section] : clone(settings.value[section]) as any;
        }
        drafts.value = next;
    }

    async function save(section: Section): Promise<boolean> {
        saving.value = true;
        const response = await FetchNUI('nui/admin:save', { section, value: drafts.value[section] }, true);
        saving.value = false;

        if (!response.success) {
            notify(errorText(response.error), 'error');
            return false;
        }

        if (!isNative && settings.value) {
            (settings.value as any)[section] = clone(drafts.value[section]);
            overridden.value[section] = true;
            return true;
        }

        await load([section]);
        notify(t('admin.toast.saved'));
        return true;
    }

    function discard(section: Section) {
        if (settings.value) (drafts.value as any)[section] = clone(settings.value[section]);
    }

    async function reset(section: Section): Promise<boolean> {
        saving.value = true;
        const response = await FetchNUI('nui/admin:reset', { section }, true);
        saving.value = false;

        if (!response.success) {
            notify(errorText(response.error), 'error');
            return false;
        }

        if (!isNative && settings.value && defaults.value) {
            (settings.value as any)[section] = clone(defaults.value[section]);
            overridden.value[section] = false;
            discard(section);
            return true;
        }

        await load([section]);
        notify(t('admin.toast.reset'));
        return true;
    }

    async function give(name: string, count = 1) {
        const response = await FetchNUI('nui/admin:give', { name, count }, true);
        if (!response.success) return notify(errorText(response.error), 'error');
        notify(t('admin.toast.given', count, name));
    }

    function show() {
        open.value = true;
        page.value = 'overview';
        load(sections);
    }

    function close() {
        modalOpen.value = false;
        open.value = false;
        FetchNUI('nui/admin:close');
    }

    return {
        open, page, selectedFood, modalOpen, loading, saving, settings, defaults, drafts, overridden, items, inventory, framework, stats, toast, dirtySections,
        isDirty, load, save, discard, reset, give, show, close, notify,
    };
});
