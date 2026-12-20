/** Configuration for Ehlers' Directional Movement Hann (DMH). */
export interface DirectionalMovementHannParams {
    /** Number of Hann taps and inverse EMA gain, at least 1. Default: 14. */
    length?: number;
}

/** Returns Ehlers' default length of 14. */
export function defaultParams(): Required<DirectionalMovementHannParams> {
    return { length: 14 };
}

/** Builds the DMH mnemonic from the length. */
export function directionalMovementHannMnemonic(params: DirectionalMovementHannParams = {}): string {
    return `dmh(${params.length ?? defaultParams().length})`;
}
