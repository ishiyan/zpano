import { barComponentMnemonic } from '../../../entities/bar-component.js';
import { quoteComponentMnemonic } from '../../../entities/quote-component.js';
import { tradeComponentMnemonic } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { defaultParams, EvenBetterSinewaveParams, evenBetterSinewaveMnemonic } from './params.js';

export { EvenBetterSinewaveOutput } from './output.js';
export { defaultParams, EvenBetterSinewaveParams, evenBetterSinewaveMnemonic } from './params.js';

const PRIMING_COUNT = 5;
const ALLOWED_KEYS = new Set(['duration', 'smoothingPeriod', 'barComponent', 'quoteComponent', 'tradeComponent']);

/** John Ehlers' Even Better Sinewave (Cycle Analytics for Traders, Listing 12-1). */
export class EvenBetterSinewave extends LineIndicator {
    private readonly pole: number;
    private readonly highPassGain: number;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private previousSample = 0;
    private previousHighPass = 0;
    private previousFiltered = 0;
    private olderFiltered = 0;
    private normalized = 0;
    private sampleCount = 0;

    public constructor(params: EvenBetterSinewaveParams = {}) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!ALLOWED_KEYS.has(key) || value === null) {
                throw new Error(`invalid Even Better Sinewave parameter '${key}'`);
            }
        }

        const defaults = defaultParams();
        const { duration = defaults.duration, smoothingPeriod = defaults.smoothingPeriod } = params;
        if (!Number.isFinite(duration) || duration < 5) {
            throw new Error('duration must be finite and at least 5');
        }
        if (!Number.isFinite(smoothingPeriod) || smoothingPeriod < 2) {
            throw new Error('smoothingPeriod must be finite and at least 2');
        }

        const highPassAngle = 2.0 * Math.PI / duration;
        this.pole = (1.0 - Math.sin(highPassAngle)) / Math.cos(highPassAngle);
        this.highPassGain = 0.5 * (1.0 + this.pole);
        const smootherAngle = Math.SQRT2 * Math.PI / smoothingPeriod;
        const damping = Math.exp(-smootherAngle);
        this.c2 = 2.0 * damping * Math.cos(smootherAngle);
        this.c3 = -damping * damping;
        this.c1 = 1.0 - this.c2 - this.c3;
        if (!(0 < this.pole && this.pole < 1 && 0 < damping && damping < 1 && this.c1 > 0)) {
            throw new Error('periods must yield resolvable stable filter coefficients');
        }

        if (params.barComponent !== undefined && barComponentMnemonic(params.barComponent) === '??') {
            throw new Error('invalid barComponent');
        }
        if (params.quoteComponent !== undefined && quoteComponentMnemonic(params.quoteComponent) === '??') {
            throw new Error('invalid quoteComponent');
        }
        if (params.tradeComponent !== undefined && tradeComponentMnemonic(params.tradeComponent) === '??') {
            throw new Error('invalid tradeComponent');
        }
        this.mnemonic = evenBetterSinewaveMnemonic(params);
        this.description = `Even Better Sinewave (EBS) ${this.mnemonic}`;
        this.barComponent = params.barComponent;
        this.quoteComponent = params.quoteComponent;
        this.tradeComponent = params.tradeComponent;
        this.primed = false;
    }

    /** Clears the streaming history and priming state. */
    public reset(): void {
        this.previousSample = 0;
        this.previousHighPass = 0;
        this.previousFiltered = 0;
        this.olderFiltered = 0;
        this.normalized = 0;
        this.sampleCount = 0;
        this.primed = false;
    }

    /** Last accepted public output, or NaN during warm-up. */
    public get value(): number {
        return this.primed ? this.normalized : Number.NaN;
    }

    /** Describes the scalar output of the Even Better Sinewave. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.EvenBetterSinewave, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }

    /** Consumes one sample or returns NaN for a missing observation. */
    public update(sample: number): number {
        if (Number.isNaN(sample)) {
            return Number.NaN;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }

        const highPass = this.highPassGain * (sample - this.previousSample) + this.pole * this.previousHighPass;
        const { previousFiltered, olderFiltered } = this;
        const filtered = this.c1 * (highPass + this.previousHighPass) / 2.0
            + this.c2 * previousFiltered + this.c3 * olderFiltered;
        const meanWave = (filtered + previousFiltered + olderFiltered) / 3.0;
        const meanPower = (filtered * filtered + previousFiltered * previousFiltered
            + olderFiltered * olderFiltered) / 3.0;
        const normalized = meanPower !== 0 ? meanWave / Math.sqrt(meanPower) : this.normalized;
        if (!Number.isFinite(highPass) || !Number.isFinite(filtered) || !Number.isFinite(meanWave)
            || !Number.isFinite(meanPower) || !Number.isFinite(normalized)) {
            throw new Error('Even Better Sinewave arithmetic overflowed');
        }

        this.previousSample = sample;
        this.previousHighPass = highPass;
        this.olderFiltered = previousFiltered;
        this.previousFiltered = filtered;
        this.normalized = normalized;
        // The oldest filtered term first has its full feedforward history on sample five.
        if (!this.primed) {
            this.sampleCount++;
            this.primed = this.sampleCount === PRIMING_COUNT;
        }
        return this.value;
    }
}
