import { BarComponent } from '../../../entities/bar-component';
import { QuoteComponent } from '../../../entities/quote-component';
import { TradeComponent } from '../../../entities/trade-component';
import { buildMetadata } from '../../core/build-metadata';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { LineIndicator } from '../../core/line-indicator';
import { RoofingFilter } from '../roofing-filter/roofing-filter';
import { MesaStochasticParams, defaultParams, mesaStochasticMnemonic } from './params';

export { MesaStochasticOutput } from './output';
export { MesaStochasticParams, defaultParams, mesaStochasticMnemonic };

const allowedParameters = new Set([
    'length', 'shortestCyclePeriod', 'longestCyclePeriod', 'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** Streams Ehlers' Roofing Filter, rolling stochastic, and final SuperSmoother (book listing 7-4). */
export class MesaStochastic extends LineIndicator {
    private readonly roofing: RoofingFilter;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly window: Float64Array;

    private writeIndex = 0;
    private windowCount = 0;
    private normalizedCount = 0;
    private previousStochastic = 0;
    private output1 = 0;
    private output2 = 0;
    private currentValue = Number.NaN;

    public static default(): MesaStochastic {
        return new MesaStochastic();
    }

    public static fromParams(params?: MesaStochasticParams): MesaStochastic {
        return new MesaStochastic(params);
    }

    public constructor(params: MesaStochasticParams = {}) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid MESA Stochastic parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            length = defaults.length, shortestCyclePeriod = defaults.shortestCyclePeriod,
            longestCyclePeriod = defaults.longestCyclePeriod, barComponent, quoteComponent, tradeComponent,
        } = params;
        if (!Number.isSafeInteger(length) || length < 2) {
            throw new Error('length must be an integer at least 2');
        }
        for (const [name, component, enumeration] of [
            ['barComponent', barComponent, BarComponent],
            ['quoteComponent', quoteComponent, QuoteComponent],
            ['tradeComponent', tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error(`invalid MESA Stochastic component '${name}'`);
            }
        }
        this.roofing = new RoofingFilter({ shortestCyclePeriod, longestCyclePeriod, highpassPoles: 2 });
        const smootherAngle = Math.SQRT2 * Math.PI / shortestCyclePeriod;
        const a1 = Math.exp(-smootherAngle);
        this.c2 = 2.0 * a1 * Math.cos(smootherAngle);
        this.c3 = -a1 * a1;
        this.c1 = 1.0 - this.c2 - this.c3;
        this.window = new Float64Array(length);
        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.mnemonic = mesaStochasticMnemonic(params);
        this.description = `MESA Stochastic (MESTO) ${this.mnemonic}`;
        this.primed = false;
    }

    /** Clears the rolling window and all filter histories. */
    public reset(): void {
        this.roofing.reset();
        this.window.fill(0);
        this.writeIndex = this.windowCount = this.normalizedCount = 0;
        this.previousStochastic = this.output1 = this.output2 = 0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    /** Returns the number of observations before the first visible output. */
    public warmupBars(): number {
        return this.window.length + 5;
    }

    /** Returns the latest visible output, or NaN before priming. */
    public value(): number {
        return this.currentValue;
    }

    /** Describes the indicator and its scalar output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.MesaStochastic, this.mnemonic, this.description, [
            { mnemonic: this.mnemonic, description: this.description },
        ]);
    }

    /** Consumes one scalar observation and returns the current MESA Stochastic. */
    public update(sample: number): number {
        const roofing = this.roofing.update(sample);
        if (Number.isNaN(roofing)) {
            return Number.NaN;
        }

        const length = this.window.length;
        this.window[this.writeIndex] = roofing;
        this.writeIndex = (this.writeIndex + 1) % length;
        if (this.windowCount < length) {
            this.windowCount++;
            if (this.windowCount < length) {
                return Number.NaN;
            }
        }

        let highest = roofing;
        let lowest = roofing;
        for (const value of this.window) {
            if (value > highest) {
                highest = value;
            }
            if (value < lowest) {
                lowest = value;
            }
        }
        const span = highest - lowest;
        const stochastic = span !== 0 ? (roofing - lowest) / span : 0.5;

        const output = this.c1 * (stochastic + this.previousStochastic) / 2.0
            + this.c2 * this.output1 + this.c3 * this.output2;
        this.previousStochastic = stochastic;
        this.output2 = this.output1;
        this.output1 = output;
        if (this.normalizedCount < 3) {
            this.normalizedCount++;
            if (this.normalizedCount < 3) {
                return Number.NaN;
            }
            this.primed = true;
        }
        this.currentValue = output;
        return output;
    }
}
