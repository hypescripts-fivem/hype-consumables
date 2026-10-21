const resourceName = (): string => (window as any).GetParentResourceName?.() ?? 'hype-consumables';

export const isNative = !!(window as any).invokeNative;

export interface NuiResponse<T = unknown> {
    success: boolean;
    error?: string;
    data?: T;
}

export async function FetchNUI<T = unknown>(event: string, data?: unknown, mock?: T): Promise<NuiResponse<T>> {
    if (!isNative) {
        return { success: true, data: mock };
    }

    const response = await fetch(`https://${resourceName()}/${event}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data ?? {}),
    });

    return response.json();
}

/** Flattens a nested locale object into ox_lib style "a.b" keys */
export const flatten = (source: Record<string, any>, prefix = '', out: Record<string, string> = {}): Record<string, string> => {
    for (const [key, value] of Object.entries(source)) {
        const path = prefix ? `${prefix}.${key}` : key;
        if (value && typeof value === 'object') flatten(value, path, out);
        else out[path] = String(value);
    }
    return out;
};

/** Converts FiveM key names to short labels ("BACK" -> "⌫") */
export const keyLabel = (key?: string): string => {
    if (!key) return '?';
    const map: Record<string, string> = { BACK: '⌫', BACKSPACE: '⌫', RETURN: '↵', ESCAPE: 'ESC', SPACE: '␣' };
    return map[key.toUpperCase()] ?? key.toUpperCase();
};
