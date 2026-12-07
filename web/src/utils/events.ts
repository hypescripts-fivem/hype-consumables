import { useFoodStore, type ConsumePayload, type FoodSummary, type OfferPayload, type TransferPayload } from '../store';
import { FetchNUI, isNative } from './index';
import { useAdminStore } from '../admin/store';

interface NuiMessage {
    action: string;
    payload: any;
}

/** Lua -> NUI messages (same names as the SendNUIMessage calls in client/*.lua) */
export function messageEvent() {
    const store = useFoodStore();
    const admin = useAdminStore();

    const handlers: Record<string, (payload: any) => void> = {
        'nui/consume:show': (payload: ConsumePayload) => store.ShowConsume(payload),
        'nui/consume:update': (payload: Partial<ConsumePayload>) => store.UpdateConsume(payload),
        'nui/consume:hide': () => store.HideConsume(),
        'nui/transfer:open': (payload: TransferPayload) => store.OpenTransfer(payload),
        'nui/transfer:select': (payload: { selected: number }) => store.SelectTransfer(payload.selected),
        'nui/transfer:close': () => store.HideTransfer(),
        'nui/offer:show': (payload: OfferPayload) => store.ShowOffer(payload),
        'nui/offer:hide': () => store.HideOffer(),
        'nui/inspect': (payload: { food: FoodSummary }) => store.ShowInspect(payload.food),
        'nui/admin:open': () => admin.show(),
        'nui/admin:close': () => (admin.open = false),
    };

    window.addEventListener('message', ({ data }: MessageEvent<NuiMessage>) => {
        const handler = handlers[data?.action];

        if (handler) {
            handler(data.payload);
        } else if (data?.action) {
            console.warn(`Unknown action received: ${data.action}`);
        }
    });

    FetchNUI<{ locales: Record<string, string>; keys: Record<string, string> }>('nui/ready').then((response) => {
        if (response.data) store.Init(response.data);
    });
}

export function keydownEvent() {
    window.addEventListener('keydown', (event) => {
        if (!isNative) browserPreview(event.code);
    });

    if (!isNative) startPreview();
}

/* ---------- Browser preview (outside the game) ---------- */

const previewFood = (amount: number, overrides: Partial<FoodSummary> = {}): FoodSummary => ({
    name: 'burger',
    label: 'Burger',
    unit: 'g',
    single: false,
    amount,
    initialAmount: 200,
    biteSize: 20,
    bitesLeft: Math.ceil(amount / 20),
    totalBites: 10,
    perishable: true,
    expiresAt: Math.floor(Date.now() / 1000) + 41 * 3600 + 25 * 60,
    spoiled: false,
    category: 'fresh_food',
    now: Math.floor(Date.now() / 1000),
    ...overrides,
});

function startPreview() {
    if (new URLSearchParams(window.location.search).has('admin')) return useAdminStore().show();

    useFoodStore().ShowConsume({ food: previewFood(120), biting: false });
    console.info('Preview: E bite, H give / next, Y/N send / cancel, O offer, I inspect, S spoiled, W water');
}

/** E bite, H give / next, Y/N send / cancel, O incoming offer, I inspect, S spoiled, W water */
function browserPreview(code: string) {
    const store = useFoodStore();
    if (useAdminStore().open) return;
    const food = store.consume.food ?? previewFood(200);

    switch (code) {
        case 'KeyE': {
            if (store.consume.biting) return;
            const amount = Math.max(0, food.amount - Math.min(food.biteSize, food.amount));
            store.UpdateConsume({ biting: true });
            setTimeout(() => {
                if (amount <= 0) {
                    store.HideConsume();
                    setTimeout(() => store.ShowConsume({ food: previewFood(200), biting: false }), 1200);
                    return;
                }
                store.UpdateConsume({ biting: false, food: { ...food, amount, bitesLeft: Math.ceil(amount / food.biteSize) } });
            }, 800);
            return;
        }
        case 'KeyH': {
            const players = [
                { id: 12, distance: 1.2 },
                { id: 7, name: 'John Doe', distance: 2.4 },
            ];
            if (!store.transfer.visible) return store.OpenTransfer({ food, players, selected: players[0].id });
            const index = players.findIndex((p) => p.id === store.transfer.selected);
            return store.SelectTransfer(players[(index + 1) % players.length].id);
        }
        case 'KeyO':
            return store.ShowOffer({ id: Date.now(), from: 12, food: previewFood(80), timeout: 20 });
        case 'KeyI':
            return store.ShowInspect(previewFood(60, { expiresAt: Math.floor(Date.now() / 1000) + 50 * 60 }));
        case 'KeyS':
            return store.UpdateConsume({ food: { ...food, spoiled: true, expiresAt: Math.floor(Date.now() / 1000) - 60 } });
        case 'KeyW':
            return store.ShowConsume({
                food: previewFood(300, { name: 'water', label: 'Su', unit: 'ml', initialAmount: 500, biteSize: 100, bitesLeft: 3, totalBites: 5, perishable: false, expiresAt: undefined, category: 'basic_drink' }),
                biting: false,
            });
        case 'KeyQ':
        case 'KeyX':
            return store.HideConsume();
        case 'KeyY':
        case 'KeyN':
            if (store.transfer.visible) return store.HideTransfer();
            return store.HideOffer();
    }
}
