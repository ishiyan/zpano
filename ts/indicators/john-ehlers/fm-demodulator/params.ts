/** Configuration of Ehlers' FM Demodulator (FMD). */
export interface FmDemodulatorParams {
    /** Positive integer smoother critical period, default 30. */
    period?: number;
    /** Fixed input contract, default close_open. */
    inputMode?: 'close_open' | 'close_difference';
}

/** Returns the article's thirty-bar smoother and paired-input defaults. */
export function defaultParams(): FmDemodulatorParams {
    return { period: 30, inputMode: 'close_open' };
}

/** Builds the FMD mnemonic, including a non-default input mode. */
export function fmDemodulatorMnemonic(params: FmDemodulatorParams): string {
    const mode = params.inputMode === 'close_difference' ? ',close_difference' : '';
    return `fmd(${params.period ?? 30}${mode})`;
}
