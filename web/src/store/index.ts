import { defineStore } from 'pinia';
import { flatten, isNative } from '../utils';
import previewLocale from '../../../locales/tr.json';

/** Same shape as GetFoodSummary on the server. Display only. */
export interface FoodSummary {
    name: string;
    label: string;
    unit: 'g' | 'ml' | 'portion';
    single: boolean;
    amount: number;
    initialAmount: number;
    biteSize: number;
    bitesLeft: number;
    totalBites: number;
    perishable: boolean;
    expiresAt?: number;
    spoiled: boolean;
    category: string;
    /** The server's os.time(), used to compute the clock offset */
    now: number;
}

export type KeyName = 'bite' | 'drop' | 'stop' | 'give' | 'accept' | 'decline';

export interface Candidate {
    id: number;
    name?: string;
    distance: number;
}

export interface ConsumePayload {
    food: FoodSummary;
    biting: boolean;
    keys?: Partial<Record<KeyName, string>>;
}

export interface OfferPayload {
    id: number;
    from: number;
    fromName?: string;
    food: FoodSummary;
    timeout: number;
    keys?: Partial<Record<KeyName, string>>;
}

export interface TransferPayload {
    food: FoodSummary;
    players: Candidate[];
    selected: number;
    keys?: Partial<Record<KeyName, string>>;
}

const defaultKeys: Record<KeyName, string> = { bite: 'E', drop: 'Q', stop: 'X', give: 'H', accept: 'Y', decline: 'N' };

let inspectTimer: ReturnType<typeof setTimeout> | undefined;

export const useFoodStore = defineStore('Food', {
    state: () => ({
        locales: (isNative ? {} : flatten(previewLocale)) as Record<string, string>,
        keys: { ...defaultKeys } as Record<KeyName, string>,
        /** Server time - local time (s) */
        clockOffset: 0,

        consume: {
            visible: false,
            food: null as FoodSummary | null,
            biting: false,
        },

        transfer: {
            visible: false,
            food: null as FoodSummary | null,
            players: [] as Candidate[],
            selected: null as number | null,
        },

        offer: {
            visible: false,
            id: 0,
            from: 0,
            fromName: undefined as string | undefined,
            food: null as FoodSummary | null,
            timeout: 20,
            receivedAt: 0,
        },

        inspect: {
            visible: false,
            food: null as FoodSummary | null,
        },
    }),

    getters: {
        t: (state) => (key: string, ...args: (string | number)[]): string => {
            const text = state.locales[key] ?? key;
            let index = 0;
            return text.replace(/%s/g, () => String(args[index++] ?? ''));
        },
    },

    actions: {
        Init(data: { locales?: Record<string, string>; keys?: Partial<Record<KeyName, string>> }) {
            if (data.locales && Object.keys(data.locales).length) this.locales = data.locales;
            this.SetKeys(data.keys);
        },

        SetKeys(keys?: Partial<Record<KeyName, string>>) {
            if (keys) this.keys = { ...this.keys, ...keys } as Record<KeyName, string>;
        },

        SyncClock(food?: FoodSummary | null) {
            if (food?.now) this.clockOffset = food.now - Date.now() / 1000;
        },

        /* ---------- Consume ---------- */

        ShowConsume(payload: ConsumePayload) {
            this.SetKeys(payload.keys);
            this.UpdateConsume(payload);
            this.consume.visible = true;
        },

        UpdateConsume(payload: Partial<ConsumePayload>) {
            if (payload.food) {
                this.consume.food = payload.food;
                this.SyncClock(payload.food);
            }
            if (payload.biting !== undefined) this.consume.biting = payload.biting;
        },

        HideConsume() {
            this.consume.visible = false;
        },

        /* ---------- Transfer ---------- */

        OpenTransfer(payload: TransferPayload) {
            this.SetKeys(payload.keys);
            this.transfer.food = payload.food;
            this.transfer.players = payload.players;
            this.transfer.selected = payload.selected;
            this.transfer.visible = true;
            this.SyncClock(payload.food);
        },

        SelectTransfer(selected: number) {
            this.transfer.selected = selected;
        },

        HideTransfer() {
            this.transfer.visible = false;
        },

        /* ---------- Incoming offer ---------- */

        ShowOffer(payload: OfferPayload) {
            this.SetKeys(payload.keys);
            this.offer = {
                visible: true,
                id: payload.id,
                from: payload.from,
                fromName: payload.fromName,
                food: payload.food,
                timeout: payload.timeout,
                receivedAt: Date.now(),
            };
            this.SyncClock(payload.food);
        },

        HideOffer() {
            this.offer.visible = false;
        },

        /* ---------- Inspect ---------- */

        ShowInspect(food: FoodSummary) {
            this.inspect.food = food;
            this.inspect.visible = true;
            this.SyncClock(food);

            clearTimeout(inspectTimer);
            inspectTimer = setTimeout(() => (this.inspect.visible = false), 6000);
        },
    },
});
