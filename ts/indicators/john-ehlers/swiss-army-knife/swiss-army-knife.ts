import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { defaultParams, SwissArmyKnifeFilterType, SwissArmyKnifeParams, swissArmyKnifeMnemonic } from './params.js';

const filterTypes = new Set(['EMA', 'SMA', 'Gauss', 'Butter', 'Smooth', 'HP', '2PHP', 'BP', 'BS']);
const allowedParameters = new Set(['filterType', 'n', 'period', 'delta', 'barComponent', 'quoteComponent', 'tradeComponent']);

interface Coefficients {
    c0: number;
    c1: number;
    b0: number;
    b1: number;
    b2: number;
    a1: number;
    a2: number;
}

function filterCoefficients(filterType: SwissArmyKnifeFilterType, n: number, period: number, delta: number): Coefficients {
    const c = { c0: 1, c1: 0, b0: 1, b1: 0, b2: 0, a1: 0, a2: 0 };
    const angle = 2 * Math.PI / period;
    switch (filterType) {
        case 'EMA':
        case 'HP': {
            const cosine = Math.cos(angle);
            const alpha = (cosine + Math.sin(angle) - 1) / cosine;
            c.a1 = 1 - alpha;
            if (filterType === 'EMA') {
                c.b0 = alpha;
            } else {
                c.c0 = 1 - alpha / 2;
                c.b1 = -1;
            }
            break;
        }
        case 'SMA':
            c.c1 = c.b0 = 1 / n;
            c.a1 = 1;
            break;
        case 'Gauss':
        case 'Butter':
        case '2PHP': {
            const beta = (1 + Math.SQRT2) * (1 - Math.cos(angle));
            const alpha = -beta + Math.sqrt(beta * beta + 2 * beta);
            c.a1 = 2 * (1 - alpha);
            c.a2 = -(1 - alpha) * (1 - alpha);
            if (filterType === 'Gauss') {
                c.c0 = alpha * alpha;
            } else if (filterType === 'Butter') {
                c.c0 = alpha * alpha / 4;
                c.b1 = 2;
                c.b2 = 1;
            } else {
                c.c0 = (1 - alpha / 2) * (1 - alpha / 2);
                c.b1 = -2;
                c.b2 = 1;
            }
            break;
        }
        case 'Smooth':
            c.c0 = 0.25;
            c.b1 = 2;
            c.b2 = 1;
            break;
        case 'BP':
        case 'BS': {
            const beta = Math.cos(angle);
            const gamma = 1 / Math.cos(4 * Math.PI * delta / period);
            const alpha = gamma - Math.sqrt(gamma * gamma - 1);
            c.a1 = beta * (1 + alpha);
            c.a2 = -alpha;
            if (filterType === 'BP') {
                c.c0 = (1 - alpha) / 2;
                c.b2 = -1;
            } else {
                c.c0 = (1 + alpha) / 2;
                c.b1 = -2 * beta;
                c.b2 = 1;
            }
            break;
        }
    }
    return c;
}

/** Streams one of Ehlers' nine filters using the original startup gate. */
export class SwissArmyKnife extends LineIndicator {
    private readonly filterType: SwissArmyKnifeFilterType;
    private readonly n: number;
    private readonly coefficients: Coefficients;
    private readonly history: Float64Array;
    private writeIndex = 0;
    private remaining: number;
    private filtered = 0;
    private previousFiltered = 0;
    private currentValue = Number.NaN;

    public constructor(params: SwissArmyKnifeParams = {}) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid Swiss Army Knife parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            filterType = defaults.filterType, n = defaults.n, period = defaults.period, delta = defaults.delta,
            barComponent, quoteComponent, tradeComponent,
        } = params;
        if (!filterTypes.has(filterType)) {
            throw new Error(`unknown Swiss Army Knife filter type: ${filterType}`);
        }
        const minimum = filterType === 'SMA' ? 1 : 0;
        if (!Number.isSafeInteger(n) || n < minimum) {
            throw new Error(`n must be an integer >= ${minimum} for ${filterType}`);
        }
        if (!Number.isFinite(period) || period <= 4) {
            throw new Error('period must be finite and exceed 4 bars');
        }
        if (!Number.isFinite(delta) || delta < 0.05 || delta > 0.5) {
            throw new Error('delta must be in [0.05, 0.5]');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid Swiss Army Knife input component');
            }
        }

        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.mnemonic = swissArmyKnifeMnemonic({ filterType, n, period, delta, barComponent, quoteComponent, tradeComponent });
        this.description = `Swiss Army Knife (SAKN) ${this.mnemonic}`;
        this.filterType = filterType;
        this.n = this.remaining = n;
        this.coefficients = filterCoefficients(filterType, n, period, delta);
        this.history = new Float64Array(Math.max(n, 2));
        this.primed = false;
    }

    /** Restores zero prehistory and restarts priming. */
    public reset(): void {
        this.history.fill(0);
        this.writeIndex = this.filtered = this.previousFiltered = 0;
        this.remaining = this.n;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    /** Returns the number of accepted observations before the first output. */
    public warmupBars(): number { return this.n; }

    /** Returns the latest visible output. */
    public value(): number { return this.currentValue; }

    /** Describes the indicator and its filtered scalar output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.SwissArmyKnife, this.mnemonic, this.description, [
            { mnemonic: this.mnemonic, description: this.description },
        ]);
    }

    /** Consumes a sample, skipping NaN and rejecting non-finite arithmetic. */
    public update(sample: number): number {
        if (Number.isNaN(sample)) {
            return Number.NaN;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }

        const length = this.history.length;
        let filtered: number;
        if (this.remaining > 0) {
            switch (this.filterType) {
                case 'HP':
                case '2PHP':
                    filtered = 0;
                    break;
                case 'Smooth':
                    filtered = this.filtered;
                    break;
                default:
                    filtered = sample;
            }
        } else {
            const input1 = this.history[(this.writeIndex + length - 1) % length];
            const input2 = this.history[(this.writeIndex + length - 2) % length];
            const delayed = this.n === 0 ? sample : this.history[(this.writeIndex + length - this.n) % length];
            const c = this.coefficients;
            filtered = c.c0 * (c.b0 * sample + c.b1 * input1 + c.b2 * input2)
                + c.a1 * this.filtered + c.a2 * this.previousFiltered - c.c1 * delayed;
            if (!Number.isFinite(filtered)) {
                throw new Error('non-finite filter arithmetic');
            }
        }

        this.history[this.writeIndex] = sample;
        this.writeIndex = (this.writeIndex + 1) % length;
        this.previousFiltered = this.filtered;
        this.filtered = filtered;
        if (this.remaining > 0) {
            this.remaining--;
            return Number.NaN;
        }
        this.primed = true;
        this.currentValue = filtered;
        return filtered;
    }
}
