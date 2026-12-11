/** Configuration of Ehlers' AM Detector (AMD). */
export interface AmDetectorParams {
    /** Positive integer number of differences per maximum, default 4. */
    envelopeLength?: number;
    /** Positive integer number of complete envelopes per average, default 8. */
    averageLength?: number;
    /** Fixed input contract; default close_open. */
    inputMode?: 'close_open' | 'close_difference';
}

/** Returns the article's four-bar envelope and eight-bar average defaults. */
export function defaultParams(): AmDetectorParams {
    return { envelopeLength: 4, averageLength: 8, inputMode: 'close_open' };
}

/** Builds the AMD mnemonic, including a non-default input mode. */
export function amDetectorMnemonic(params: AmDetectorParams): string {
    const mode = params.inputMode === 'close_difference' ? ',close_difference' : '';
    return `amd(${params.envelopeLength ?? 4},${params.averageLength ?? 8}${mode})`;
}
