import { Bar } from '../../../entities/bar';
import {
    BarComponent,
    DefaultBarComponent,
    barComponentMnemonic,
    barComponentValue,
} from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import {
    DefaultQuoteComponent,
    QuoteComponent,
    quoteComponentMnemonic,
    quoteComponentValue,
} from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import {
    DefaultTradeComponent,
    TradeComponent,
    tradeComponentMnemonic,
    tradeComponentValue,
} from '../../../entities/trade-component';
import { buildMetadata } from '../../core/build-metadata';
import { Indicator } from '../../core/indicator';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { IndicatorOutput } from '../../core/indicator-output';
import { LaguerreFilterOutput } from './output';
import {
    LaguerreFilterParams,
    Params,
    defaultParams,
    formatNumber,
    laguerreFilterMnemonic,
    laguerreFilterUltimateSmootherMnemonic,
} from './params';

export {
    LaguerreFilterOutput,
    LaguerreFilterParams,
    Params,
    defaultParams,
    formatNumber,
    laguerreFilterMnemonic,
    laguerreFilterUltimateSmootherMnemonic,
};

const SQRT_TWO = Math.SQRT2;
const PASSTHROUGH_COUNT = 3;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'gamma',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface LaguerreFilterResult {
    readonly laguerre: number;
    readonly ultimateSmoother: number;
}

export interface LaguerreFilterState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly output1: number;
    readonly output2: number;
    readonly stages: readonly [number, number, number, number, number];
}

export interface ResolvedLaguerreFilterParams {
    readonly length: number;
    readonly gamma: number;
}

function validateLength(value: unknown): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < 1.0) {
        throw new Error('length must be a finite real >= 1');
    }
    return value;
}

function validateGamma(value: unknown): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || !(value >= 0.0 && value < 1.0)) {
        throw new Error('gamma must satisfy 0 <= gamma < 1');
    }
    return value;
}

function validateSample(value: unknown): number {
    if (typeof value !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(value) && !Number.isNaN(value)) {
        throw new Error('input must not be infinite');
    }
    return value;
}

/** Ehlers' July 2025 five-tap Laguerre Filter with Ultimate Smoother L0 stage. */
export class LaguerreFilter implements Indicator {
    public readonly parameters: ResolvedLaguerreFilterParams;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicUltimateSmoother: string;
    private readonly descriptionUltimateSmoother: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private output1 = 0.0;
    private output2 = 0.0;
    private stageValues: [number, number, number, number, number] = [0.0, 0.0, 0.0, 0.0, 0.0];
    private lastOutput: LaguerreFilterResult = {
        laguerre: Number.NaN,
        ultimateSmoother: Number.NaN,
    };

    public static default(): LaguerreFilter {
        return new LaguerreFilter(defaultParams());
    }

    public static fromParams(params?: LaguerreFilterParams): LaguerreFilter {
        return new LaguerreFilter(params);
    }

    public constructor(params?: LaguerreFilterParams) {
        if (params !== undefined && params !== null) {
            if (typeof params !== 'object' || Array.isArray(params)) {
                throw new Error('params must be an object');
            }
            for (const key of Object.keys(params)) {
                if (!ALLOWED_KEYS.has(key)) {
                    throw new Error(`unsupported parameter '${key}'`);
                }
                if ((params as Record<string, unknown>)[key] === null) {
                    throw new Error(`parameter '${key}' cannot be null`);
                }
            }
        }

        const length = validateLength(params?.length ?? 40.0);
        const gamma = validateGamma(params?.gamma ?? 0.8);

        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        if (typeof barComp !== 'number' || barComponentMnemonic(barComp) === '??') {
            throw new Error('invalid barComponent');
        }
        if (typeof quoteComp !== 'number' || quoteComponentMnemonic(quoteComp) === '??') {
            throw new Error('invalid quoteComponent');
        }
        if (typeof tradeComp !== 'number' || tradeComponentMnemonic(tradeComp) === '??') {
            throw new Error('invalid tradeComponent');
        }

        const angle = (SQRT_TWO * Math.PI) / length;
        const a1 = Math.exp(-angle);
        const b1 = 2.0 * a1 * Math.cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;

        this.parameters = { length, gamma };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;
        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: LaguerreFilterParams = {
            length,
            gamma,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        };
        this.mnemonicValue = laguerreFilterMnemonic(resolvedParams);
        this.descriptionValue = `Laguerre filter ${this.mnemonicValue}`;
        this.mnemonicUltimateSmoother =
            laguerreFilterUltimateSmootherMnemonic(resolvedParams);
        this.descriptionUltimateSmoother = `Laguerre filter Ultimate Smoother ${this.mnemonicUltimateSmoother}`;

        this.reset();
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get gamma(): number {
        return this.parameters.gamma;
    }

    public get warmupBars(): number {
        return 0;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get value(): number {
        return this.lastOutput.laguerre;
    }

    public get laguerre(): number {
        return this.lastOutput.laguerre;
    }

    public get ultimateSmoother(): number {
        return this.lastOutput.ultimateSmoother;
    }

    public get output(): LaguerreFilterResult {
        return {
            laguerre: this.lastOutput.laguerre,
            ultimateSmoother: this.lastOutput.ultimateSmoother,
        };
    }

    public get stages(): readonly [number, number, number, number, number] {
        return [
            this.stageValues[0],
            this.stageValues[1],
            this.stageValues[2],
            this.stageValues[3],
            this.stageValues[4],
        ];
    }

    public get state(): LaguerreFilterState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            output1: this.output1,
            output2: this.output2,
            stages: this.stages,
        };
    }

    public reset(): void {
        this.count = 0;
        this.price1 = 0.0;
        this.price2 = 0.0;
        this.output1 = 0.0;
        this.output2 = 0.0;
        this.stageValues = [0.0, 0.0, 0.0, 0.0, 0.0];
        this.lastOutput = {
            laguerre: Number.NaN,
            ultimateSmoother: Number.NaN,
        };
    }

    public isPrimed(): boolean {
        return this.count >= 1;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.LaguerreFilter,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                {
                    mnemonic: this.mnemonicUltimateSmoother,
                    description: this.descriptionUltimateSmoother,
                },
            ],
        );
    }

    public update(value: number): LaguerreFilterResult {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return {
                laguerre: Number.NaN,
                ultimateSmoother: Number.NaN,
            };
        }

        let l0: number;
        if (this.count < PASSTHROUGH_COUNT) {
            l0 = sample;
        } else {
            l0 =
                (1.0 - this.c1) * sample +
                (2.0 * this.c1 - this.c2) * this.price1 -
                (this.c1 + this.c3) * this.price2 +
                this.c2 * this.output1 +
                this.c3 * this.output2;
        }

        const old0 = this.stageValues[0];
        const old1 = this.stageValues[1];
        const old2 = this.stageValues[2];
        const old3 = this.stageValues[3];
        const old4 = this.stageValues[4];
        const gamma = this.parameters.gamma;

        const l1 = -gamma * old0 + old0 + gamma * old1;
        const l2 = -gamma * old1 + old1 + gamma * old2;
        const l3 = -gamma * old2 + old2 + gamma * old3;
        const l4 = -gamma * old3 + old3 + gamma * old4;
        const laguerre = (l0 + 4.0 * l1 + 6.0 * l2 + 4.0 * l3 + l4) / 16.0;

        if (
            !Number.isFinite(l0) ||
            !Number.isFinite(l1) ||
            !Number.isFinite(l2) ||
            !Number.isFinite(l3) ||
            !Number.isFinite(l4) ||
            !Number.isFinite(laguerre)
        ) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.price2 = this.price1;
        this.price1 = sample;
        this.output2 = this.output1;
        this.output1 = l0;
        this.stageValues = [l0, l1, l2, l3, l4];
        this.count += 1;
        this.lastOutput = {
            laguerre,
            ultimateSmoother: l0,
        };
        return {
            laguerre: this.lastOutput.laguerre,
            ultimateSmoother: this.lastOutput.ultimateSmoother,
        };
    }

    private wrapEntity(time: Date, computed: LaguerreFilterResult): IndicatorOutput {
        const primaryScalar = new Scalar();
        primaryScalar.time = time;
        primaryScalar.value = computed.laguerre;

        const smootherScalar = new Scalar();
        smootherScalar.time = time;
        smootherScalar.value = computed.ultimateSmoother;

        return [primaryScalar, smootherScalar];
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(sample.value));
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.barComponentFunc(sample)));
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.quoteComponentFunc(sample)));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.tradeComponentFunc(sample)));
    }
}
