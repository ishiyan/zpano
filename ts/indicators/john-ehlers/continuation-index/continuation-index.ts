import { barComponentMnemonic } from '../../../entities/bar-component.js';
import { quoteComponentMnemonic } from '../../../entities/quote-component.js';
import { tradeComponentMnemonic } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { ContinuationIndexParams, continuationIndexMnemonic, defaultParams } from './params.js';

export { ContinuationIndexOutput } from './output.js';
export { ContinuationIndexParams, continuationIndexMnemonic, defaultParams } from './params.js';

const PASSTHROUGH_COUNT = 3;
const MAX_ORDER = 10;
const ALLOWED_KEYS = new Set(['gamma', 'order', 'length', 'barComponent', 'quoteComponent', 'tradeComponent']);

class UltimateSmoother {
    private readonly c1: number;
    private readonly c2: number;
    private readonly a0: number;
    private price1 = 0;
    private price2 = 0;
    private output1 = 0;
    private output2 = 0;

    constructor(period: number) {
        const angle = Math.SQRT2 * Math.PI / period;
        const damping = Math.exp(-angle);
        this.c1 = 2.0 * damping * Math.cos(angle);
        this.c2 = damping * damping;
        this.a0 = (1.0 + this.c1 + this.c2) / 4.0;
    }

    reset(): void {
        this.price1 = this.price2 = 0;
        this.output1 = this.output2 = 0;
    }

    preview(sample: number, passthrough: boolean): number {
        if (passthrough) {
            return sample;
        }
        return (1.0 - this.a0) * sample
            + (2.0 * this.a0 - this.c1) * this.price1
            + (this.c2 - this.a0) * this.price2
            + this.c1 * this.output1
            - this.c2 * this.output2;
    }

    commit(sample: number, output: number): void {
        this.price2 = this.price1;
        this.price1 = sample;
        this.output2 = this.output1;
        this.output1 = output;
    }
}

function inverseFisher(reference: number): number {
    const exponent = 2.0 * reference;
    let exponential = Math.exp(exponent);
    if (exponential === Infinity) {
        exponential = Math.exp(-exponent);
        return (1.0 - exponential) / (1.0 + exponential);
    }
    return (exponential - 1.0) / (exponential + 1.0);
}

/** Ehlers' Continuation Index (CONI, TASC September 2025). */
export class ContinuationIndex extends LineIndicator {
    private readonly gamma: number;
    private readonly order: number;
    private readonly fast: UltimateSmoother;
    private readonly slow: UltimateSmoother;
    private readonly differences: Float64Array;
    private components: number[];
    private nextSlot = 0;
    private sampleCount = 0;
    private reference = 0;
    private currentValue = Number.NaN;

    public constructor(params: ContinuationIndexParams = {}) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!ALLOWED_KEYS.has(key) || value === null) {
                throw new Error(`invalid Continuation Index parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const { gamma = defaults.gamma, order = defaults.order, length = defaults.length } = params;
        if (!Number.isFinite(gamma) || gamma < 0 || gamma >= 1) {
            throw new Error('gamma must be finite and in [0, 1)');
        }
        if (!Number.isInteger(order) || order < 1 || order > MAX_ORDER) {
            throw new Error('order must be an integer from 1 to 10');
        }
        if (!Number.isSafeInteger(length) || length < 1) {
            throw new Error('length must be a positive integer');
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

        this.gamma = gamma;
        this.order = order;
        this.fast = new UltimateSmoother(length / 2.0);
        this.slow = new UltimateSmoother(length);
        this.components = new Array<number>(order).fill(0);
        this.differences = new Float64Array(length);
        this.primed = false;

        this.mnemonic = continuationIndexMnemonic(params);
        this.description = `Continuation Index (CONI) ${this.mnemonic}`;
        this.barComponent = params.barComponent;
        this.quoteComponent = params.quoteComponent;
        this.tradeComponent = params.tradeComponent;
    }

    /** Clears the streaming state while preserving configuration. */
    public reset(): void {
        this.fast.reset();
        this.slow.reset();
        this.components.fill(0);
        this.differences.fill(0);
        this.nextSlot = 0;
        this.sampleCount = 0;
        this.reference = 0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    /** Number of initial accepted samples that produce NaN. */
    public get warmupBars(): number {
        return this.differences.length - 1;
    }

    /** Latest value from an accepted sample, initially NaN. */
    public get value(): number {
        return this.currentValue;
    }

    /** Describes the scalar output of the Continuation Index. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.ContinuationIndex, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }

    /** Consumes one finite observation or returns NaN for a missing sample. */
    public update(sample: number): number {
        if (Number.isNaN(sample)) {
            return Number.NaN;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }

        const passthrough = this.sampleCount < PASSTHROUGH_COUNT;
        const fast = this.fast.preview(sample, passthrough);
        const slow = this.slow.preview(sample, passthrough);
        const components = [slow];
        let sum = slow;
        for (let i = 1; i < this.order; i++) {
            const previous = this.components[i - 1];
            const component = -this.gamma * previous + previous + this.gamma * this.components[i];
            components.push(component);
            sum += component;
        }
        const difference = fast - sum / this.order;
        if (!Number.isFinite(difference)) {
            throw new Error('Continuation Index arithmetic overflowed');
        }

        const magnitude = Math.abs(difference);
        let reference = this.reference;
        let value = Number.NaN;
        const length = this.differences.length;
        const primed = this.sampleCount >= length - 1;
        if (primed) {
            // Preview the ring with today's magnitude in place of the oldest entry.
            sum = magnitude;
            let index = this.nextSlot;
            for (let i = 1; i < length; i++) {
                index = (index === 0 ? length : index) - 1;
                sum += this.differences[index];
            }
            const normalizer = sum / length;
            if (!Number.isFinite(normalizer)) {
                throw new Error('Continuation Index arithmetic overflowed');
            }
            if (normalizer !== 0) {
                reference = 2.0 * difference / normalizer;
                if (!Number.isFinite(reference)) {
                    throw new Error('Continuation Index arithmetic overflowed');
                }
            }
            value = inverseFisher(reference);
        }

        this.fast.commit(sample, fast);
        this.slow.commit(sample, slow);
        this.components = components;
        this.differences[this.nextSlot] = magnitude;
        this.nextSlot = (this.nextSlot + 1) % length;
        if (this.sampleCount < Math.max(length, PASSTHROUGH_COUNT)) {
            this.sampleCount++;
        }
        this.reference = reference;
        this.currentValue = value;
        this.primed = primed;
        return value;
    }
}
