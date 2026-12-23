/** The inclusive display range of Ehlers' Swami Aroon (SWAARO). */
export interface SwamiAroonParams {
    /** First displayed period, at least four. */
    minPeriod?: number;
    /** Last displayed period, between minPeriod and 60. */
    maxPeriod?: number;
}

/** Returns the TradeStation display defaults. */
export function defaultParams(): Required<SwamiAroonParams> {
    return { minPeriod: 8, maxPeriod: 48 };
}

/** Returns the configured SWAARO mnemonic. */
export function swamiAroonMnemonic(params: SwamiAroonParams): string {
    const defaults = defaultParams();
    const { minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod } = params;
    return `swaaro(${minPeriod}, ${maxPeriod})`;
}
