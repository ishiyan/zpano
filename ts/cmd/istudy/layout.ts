const TOOL_LAYOUT_OPTIONS = new Set(['pricePaneHeight', 'indicatorPaneHeight', 'heatmapPaneHeight', 'interpolation']);
const ADDITIVE_ARRAYS = new Set(['annotations', 'lines', 'bands', 'lineAreas', 'horizontals']);

function object(value: unknown): value is Record<string, unknown> {
    return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function clone(value: unknown): unknown {
    if (Array.isArray(value)) return value.map(clone);
    if (object(value)) return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, clone(item)]));
    return value;
}

export function viewerOptions(raw: Record<string, unknown>): Record<string, unknown> {
    for (const key of ['pricePane', 'navigationPane']) {
        if (raw[key] !== undefined && raw[key] !== null && !object(raw[key])) {
            throw new Error(`layout.${key} must be an object or null`);
        }
    }
    const panes = raw.indicatorPanes;
    if (panes !== undefined && panes !== null) {
        if (!Array.isArray(panes)) throw new Error('layout.indicatorPanes must be an array or null');
        panes.forEach((pane, i) => {
            if (!object(pane)) throw new Error(`layout.indicatorPanes[${i}] must be an object`);
        });
    }
    return clone(Object.fromEntries(Object.entries(raw).filter(([key]) => !TOOL_LAYOUT_OPTIONS.has(key)))) as Record<string, unknown>;
}

export function mergeLayout(base: unknown, override: unknown, context = 'root'): unknown {
    if (!object(base) || !object(override)) return clone(override);
    const merged = clone(base) as Record<string, unknown>;
    for (const [key, value] of Object.entries(override)) {
        const original = Object.hasOwn(merged, key) ? merged[key] : undefined;
        if (Array.isArray(original) && Array.isArray(value)) {
            if (context === 'root' && key === 'indicatorPanes') {
                value.forEach((pane, i) => {
                    if (i < original.length) original[i] = mergeLayout(original[i], pane, 'pane');
                    else original.push(clone(pane));
                });
                continue;
            }
            if (context === 'pane' && (ADDITIVE_ARRAYS.has(key) || key === 'series')) {
                for (const item of value) {
                    if (key !== 'series' || !original.some(existing => JSON.stringify(existing) === JSON.stringify(item))) original.push(clone(item));
                }
                continue;
            }
        }
        const child = context === 'root' && ['pricePane', 'navigationPane'].includes(key) ? 'pane' : 'other';
        Object.defineProperty(merged, key, { value: mergeLayout(original, value, child), writable: true, enumerable: true, configurable: true });
    }
    return merged;
}
