import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { type IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { RoofFilter } from '../roof-filter.js';
import { type ModifiedRelativeStrengthIndexParams, defaultParams, modifiedRelativeStrengthIndexMnemonic } from './params.js';

/** Diagnostic values from the latest accepted sample. */
export interface ModifiedRelativeStrengthIndexState {
    readonly highPass: number;
    readonly filtered: number;
    readonly closesUp: number;
    readonly closesDown: number;
    readonly denominator: number;
    readonly rawRatio: number;
    readonly value: number;
    readonly smoothingUpdated: boolean;
}

const zeroState: ModifiedRelativeStrengthIndexState = {
    highPass: 0, filtered: 0, closesUp: 0, closesDown: 0, denominator: 0, rawRatio: 0, value: 0, smoothingUpdated: false,
};
const allowedParameters = new Set(['length', 'highpassPeriod', 'smoothingPeriod', 'barComponent', 'quoteComponent', 'tradeComponent']);

/** Smooths the finite-window gain fraction of a two-pole roofing filter (2013, Listing 7-5). */
export class ModifiedRelativeStrengthIndex extends LineIndicator {
    public readonly parameters: Readonly<ModifiedRelativeStrengthIndexParams & ReturnType<typeof defaultParams>>;
    private readonly roof: RoofFilter;
    private readonly history: number[];
    private nextIndex = 0;
    private sampleCount = 0;
    private olderValue = 0.0;
    private lastState = zeroState;

    public constructor(params: ModifiedRelativeStrengthIndexParams = defaultParams()) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('MODRSI parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error('Invalid MODRSI parameter: ' + key);
            }
        }
        const defaults = defaultParams();
        const {
            length = defaults.length, highpassPeriod = defaults.highpassPeriod, smoothingPeriod = defaults.smoothingPeriod,
            barComponent, quoteComponent, tradeComponent,
        } = params;
        if (!Number.isInteger(length) || length < 1 || length > 0xffffffff) {
            throw new Error('MODRSI length must be a positive integer that fits in an array');
        }
        this.roof = new RoofFilter(highpassPeriod, smoothingPeriod);
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('Invalid MODRSI input component');
            }
        }

        this.parameters = Object.freeze({ length, highpassPeriod, smoothingPeriod, barComponent, quoteComponent, tradeComponent });
        this.history = new Array<number>(length).fill(0.0);
        this.mnemonic = modifiedRelativeStrengthIndexMnemonic(this.parameters);
        this.description = 'Modified Relative Strength Index (MODRSI) ' + this.mnemonic;
        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.primed = false;
    }

    /** Returns the number of accepted samples preceding the first public value. */
    public warmupBars(): number { return this.parameters.length + 1; }

    /** Returns the number of accepted samples since reset. */
    public get samplesSeen(): number { return this.sampleCount; }

    /** Returns the latest accepted scalar, or NaN during warmup. */
    public get value(): number { return this.primed ? this.lastState.value : NaN; }

    /** Returns the latest diagnostics, including during warmup. */
    public get state(): ModifiedRelativeStrengthIndexState { return Object.freeze({ ...this.lastState }); }

    /** Restores zero prehistory for the configured filters and lookback. */
    public reset(): void {
        this.roof.reset();
        this.history.fill(0.0);
        this.nextIndex = 0;
        this.sampleCount = 0;
        this.olderValue = 0.0;
        this.lastState = zeroState;
        this.primed = false;
    }

    /** Processes a finite sample or skips a missing NaN. */
    public update(sample: number): number {
        if (Number.isNaN(sample)) {
            return NaN;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('MODRSI input must be finite or NaN');
        }

        const { high: highPass, filtered } = this.roof.candidate(sample);
        const length = this.history.length;
        let index = this.nextIndex;
        let newer = filtered;
        let closesUp = 0.0;
        let closesDown = 0.0;
        for (let i = 0; i < length; i++) {
            index = index === 0 ? length - 1 : index - 1;
            const older = this.history[index];
            if (newer > older) {
                closesUp += newer - older;
            } else if (newer < older) {
                closesDown += older - newer;
            }
            newer = older;
        }

        const denominator = closesUp + closesDown;
        const previous = this.lastState;
        const rawRatio = denominator !== 0.0 ? closesUp / denominator : previous.rawRatio;
        const smoothingUpdated = denominator !== 0.0 && previous.denominator !== 0.0;
        const value = smoothingUpdated
            ? this.roof.smooth(rawRatio, previous.rawRatio, previous.value, this.olderValue)
            : previous.value;
        if (!Number.isFinite(closesUp) || !Number.isFinite(closesDown) || !Number.isFinite(denominator)
            || !Number.isFinite(rawRatio) || !Number.isFinite(value)) {
            throw new Error('MODRSI arithmetic overflowed');
        }

        this.roof.commit(sample, highPass, filtered);
        this.history[this.nextIndex] = filtered;
        this.nextIndex = (this.nextIndex + 1) % length;
        // The output lags advance even when the denominator guard holds the value.
        this.olderValue = previous.value;
        this.lastState = { highPass, filtered, closesUp, closesDown, denominator, rawRatio, value, smoothingUpdated };
        this.sampleCount++;
        this.primed = this.sampleCount > this.warmupBars();
        return this.value;
    }

    /** Describes the scalar output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.ModifiedRelativeStrengthIndex, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }
}
