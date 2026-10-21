import { computed, onScopeDispose, ref, type Ref } from 'vue';
import { useFoodStore } from '../store';
import type { FoodSummary } from '../store';

const now = ref(Date.now() / 1000);
let users = 0;
let timer: ReturnType<typeof setInterval> | undefined;

/** Server time (os.time scale), updated every second and corrected by the server clock offset */
export function useServerClock() {
    const store = useFoodStore();

    if (users++ === 0) timer = setInterval(() => (now.value = Date.now() / 1000), 1000);
    onScopeDispose(() => {
        if (--users === 0) clearInterval(timer);
    });

    return computed(() => now.value + store.clockOffset);
}

/** Formats the remaining time as "1d 4h" / "3h 20min" / "12min" */
export function formatDuration(seconds: number, t: (key: string, ...args: (string | number)[]) => string): string {
    const total = Math.max(0, Math.floor(seconds));
    const days = Math.floor(total / 86400);
    const hours = Math.floor((total % 86400) / 3600);
    const minutes = Math.max(1, Math.floor((total % 3600) / 60));

    if (days > 0) return hours > 0 ? `${t('ui.days', days)} ${t('ui.hours', hours)}` : t('ui.days', days);
    if (hours > 0) return `${t('ui.hours', hours)} ${t('ui.minutes', minutes)}`;
    return t('ui.minutes', minutes);
}

/** Display values derived from a food summary */
export function useFood(food: Ref<FoodSummary | null | undefined>) {
    const store = useFoodStore();
    const clock = useServerClock();

    const percent = computed(() => {
        const f = food.value;
        if (!f || f.initialAmount <= 0) return 0;
        return Math.max(0, Math.min(100, (f.amount / f.initialAmount) * 100));
    });

    const isDrink = computed(() => food.value?.unit === 'ml');

    const amountText = computed(() => {
        const f = food.value;
        if (!f) return '';
        if (f.single) return store.t('unit.portion');
        return `${Math.round(f.amount)} ${store.t(`unit.${f.unit}`)}`;
    });

    const initialText = computed(() => {
        const f = food.value;
        if (!f || f.single) return '';
        return `${Math.round(f.initialAmount)} ${store.t(`unit.${f.unit}`)}`;
    });

    const bitesText = computed(() => {
        const f = food.value;
        if (!f) return '';
        return store.t(isDrink.value ? 'ui.sips_left' : 'ui.bites_left', f.bitesLeft);
    });

    /** Seconds until the food spoils (null when it never spoils) */
    const secondsLeft = computed(() => {
        const f = food.value;
        if (!f || !f.perishable || !f.expiresAt) return null;
        return f.expiresAt - clock.value;
    });

    const spoiled = computed(() => !!food.value?.spoiled || (secondsLeft.value !== null && secondsLeft.value <= 0));

    return { percent, isDrink, amountText, initialText, bitesText, secondsLeft, spoiled };
}
