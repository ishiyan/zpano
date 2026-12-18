import { Bar } from '../../../entities/bar';
import { Quote } from '../../../entities/quote';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { buildMetadata } from '../../core/build-metadata';
import { Indicator } from '../../core/indicator';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { IndicatorOutput } from '../../core/indicator-output';
import { RelativeVigorIndexParams, defaultParams, relativeVigorIndexMnemonic } from './params';

const description = 'Relative Vigor Index (RVI)';
const requiresBar = 'Relative Vigor Index requires a completed OHLC bar';

/** The current RVI and signal, with NaN for unavailable values. */
export interface RelativeVigorIndexResult {
    readonly value: number;
    readonly signal: number;
}

function unavailable(): RelativeVigorIndexResult {
    return { value: NaN, signal: NaN };
}

function fir4(window: readonly number[], nextIndex: number): number {
    const newest = window[(nextIndex + 3) % 4];
    const previous = window[(nextIndex + 2) % 4];
    const older = window[(nextIndex + 1) % 4];
    const oldest = window[nextIndex];
    return (newest + 2 * previous + 2 * older + oldest) / 6;
}

/** John Ehlers' Relative Vigor Index (RVI), with fixed OHLC inputs. */
export class RelativeVigorIndex implements Indicator {
    private readonly lengthValue: number;
    private readonly triggerModeValue: 'fir' | 'lag';
    private readonly mnemonic: string;

    private readonly changes = [0, 0, 0, 0];
    private readonly ranges = [0, 0, 0, 0];
    private rawNext = 0;
    private rawCount = 0;

    private readonly filteredChanges: number[];
    private readonly filteredRanges: number[];
    private filteredNext = 0;
    private filteredCount = 0;

    private readonly rviHistory = [0, 0, 0, 0];
    private rviNext = 0;
    private rviCount = 0;
    private lastValue = 0;
    private lastSignal = NaN;

    public constructor(params: RelativeVigorIndexParams = {}) {
        for (const key of Object.keys(params)) {
            if (key !== 'length' && key !== 'triggerMode') {
                throw new Error(`invalid Relative Vigor Index parameter: ${key}`);
            }
        }
        const defaults = defaultParams();
        const length = params.length === undefined ? defaults.length : params.length;
        const triggerMode = params.triggerMode === undefined ? defaults.triggerMode : params.triggerMode;
        if (!Number.isSafeInteger(length) || length < 1) {
            throw new Error('length must be an integer of at least 1');
        }
        if (triggerMode !== 'fir' && triggerMode !== 'lag') {
            throw new Error('triggerMode must be "fir" or "lag"');
        }
        this.lengthValue = length;
        this.triggerModeValue = triggerMode;
        this.mnemonic = relativeVigorIndexMnemonic({ length, triggerMode });
        this.filteredChanges = Array<number>(length).fill(0);
        this.filteredRanges = Array<number>(length).fill(0);
    }

    public get length(): number { return this.lengthValue; }
    public get triggerMode(): 'fir' | 'lag' { return this.triggerModeValue; }

    /** Whether the main value has a full window of filtered samples. */
    public isPrimed(): boolean {
        return this.filteredCount === this.length;
    }

    /** Whether the selected signal has enough calculated RVI values. */
    public isSignalPrimed(): boolean {
        return this.rviCount >= (this.triggerMode === 'fir' ? 4 : 2);
    }

    /** The last calculated RVI, or NaN during warmup. */
    public get value(): number { return this.isPrimed() ? this.lastValue : NaN; }

    /** The last calculated signal, or NaN during warmup. */
    public get signal(): number { return this.lastSignal; }

    /** Restores startup state and preserves the configuration. */
    public reset(): void {
        this.changes.fill(0);
        this.ranges.fill(0);
        this.filteredChanges.fill(0);
        this.filteredRanges.fill(0);
        this.rviHistory.fill(0);
        this.rawNext = 0;
        this.rawCount = 0;
        this.filteredNext = 0;
        this.filteredCount = 0;
        this.rviNext = 0;
        this.rviCount = 0;
        this.lastValue = 0;
        this.lastSignal = NaN;
    }

    /** Describes the RVI and signal plots. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.RelativeVigorIndex, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `rvi-signal${this.mnemonic.slice(3)}`, description: `${description} signal` },
        ]);
    }

    /** Feeds one completed OHLC bar in chronological order. */
    public updateOHLC(openPrice: number, high: number, low: number, close: number): RelativeVigorIndexResult {
        if (Number.isNaN(openPrice) || Number.isNaN(high) || Number.isNaN(low) || Number.isNaN(close)) {
            return unavailable();
        }
        if (!Number.isFinite(openPrice) || !Number.isFinite(high) || !Number.isFinite(low) || !Number.isFinite(close)) {
            throw new Error('OHLC fields must be finite or NaN');
        }

        this.changes[this.rawNext] = close - openPrice;
        this.ranges[this.rawNext] = high - low;
        this.rawNext = (this.rawNext + 1) % 4;
        this.rawCount = Math.min(this.rawCount + 1, 4);
        if (this.rawCount < 4) {
            return unavailable();
        }

        this.filteredChanges[this.filteredNext] = fir4(this.changes, this.rawNext);
        this.filteredRanges[this.filteredNext] = fir4(this.ranges, this.rawNext);
        this.filteredNext = (this.filteredNext + 1) % this.length;
        this.filteredCount = Math.min(this.filteredCount + 1, this.length);
        if (!this.isPrimed()) {
            return unavailable();
        }

        // Recompute the two sums newest first to match the published calculation.
        let numerator = 0;
        let denominator = 0;
        let index = this.filteredNext;
        for (let i = 0; i < this.length; i++) {
            if (index === 0) {
                index = this.length;
            }
            index--;
            numerator += this.filteredChanges[index];
            denominator += this.filteredRanges[index];
        }

        const previous = this.rviCount > 0 ? this.lastValue : NaN;
        if (denominator !== 0) {
            this.lastValue = numerator / denominator;
        }

        this.rviHistory[this.rviNext] = this.lastValue;
        this.rviNext = (this.rviNext + 1) % 4;
        this.rviCount = Math.min(this.rviCount + 1, 4);
        if (this.triggerMode === 'lag') {
            this.lastSignal = previous;
        } else if (this.isSignalPrimed()) {
            this.lastSignal = fir4(this.rviHistory, this.rviNext);
        }

        return { value: this.lastValue, signal: this.lastSignal };
    }

    /** Feeds a bar and returns the value and signal with its timestamp. */
    public updateBar(sample: Bar): IndicatorOutput {
        const result = this.updateOHLC(sample.open, sample.high, sample.low, sample.close);
        return [
            new Scalar({ time: sample.time, value: result.value }),
            new Scalar({ time: sample.time, value: result.signal }),
        ];
    }

    public updateScalar(_sample: Scalar): IndicatorOutput { throw new Error(requiresBar); }
    public updateQuote(_sample: Quote): IndicatorOutput { throw new Error(requiresBar); }
    public updateTrade(_sample: Trade): IndicatorOutput { throw new Error(requiresBar); }
}
