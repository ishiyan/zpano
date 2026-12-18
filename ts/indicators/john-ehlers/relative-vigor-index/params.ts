/** Configuration for John Ehlers' Relative Vigor Index (RVI). */
export interface RelativeVigorIndexParams {
    /** Number of filtered body and range observations to sum, at least 1. */
    length?: number;
    /** The article's four-bar FIR or the book's one-bar lag. */
    triggerMode?: 'fir' | 'lag';
}

/** Returns Ehlers' defaults from the January 2002 article. */
export function defaultParams(): Required<RelativeVigorIndexParams> {
    return { length: 10, triggerMode: 'fir' };
}

/** Builds the mnemonic from the length and trigger mode. */
export function relativeVigorIndexMnemonic(params: RelativeVigorIndexParams): string {
    const defaults = defaultParams();
    return `rvi(${params.length ?? defaults.length}, ${params.triggerMode ?? defaults.triggerMode})`;
}
