import { coefficientExp, coefficientSinCos, fourierSinCos } from './roofed-autocorrelation-coefficients.js';

const dftLagStart = 3;

interface Candidate {
    readonly history: Float64Array;
    readonly dominantCycle: number;
    readonly high: number;
    readonly maximum: number;
}

/** Committed roofing values and periodogram diagnostics. */
export interface CycleState {
    readonly highPass: number;
    readonly filtered: number;
    readonly correlations: Float64Array;
    readonly smoothedPower: Float64Array;
    readonly normalizedPower: Float64Array;
    readonly normalizationMaximum: number;
    readonly dominantCycle: number;
    readonly hasCycle: boolean;
}

/** Roofed autocorrelation cycle estimator from Ehlers’ Chapter 11. */
export class RoofedAutocorrelation {
    public readonly required: number;
    private readonly highpass0: number;
    private readonly highpass1: number;
    private readonly highpass2: number;
    private readonly smoother1: number;
    private readonly smoother2: number;
    private readonly smoother3: number;
    private readonly lagSpan: number;
    private readonly cosines: Float64Array;
    private readonly sines: Float64Array;
    private history: Float64Array;
    private nextHistory: Float64Array;
    private correlations: Float64Array;
    private nextCorrelations: Float64Array;
    private power: Float64Array;
    private nextPower: Float64Array;
    private price1 = 0;
    private price2 = 0;
    private high1 = 0;
    private high2 = 0;
    private maximum = 0;
    private dominantCycle: number;

    constructor(
        private readonly minPeriod: number,
        private readonly maxPeriod: number,
        private readonly averagingLength: number,
        highpassPeriod: number,
        smoothingPeriod: number,
        private readonly periodogramDecay: number,
        name: string,
    ) {
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) || minPeriod < 6 || maxPeriod < minPeriod) {
            throw new Error('require integer bounds maxPeriod >= minPeriod >= 6');
        }
        if (!Number.isSafeInteger(averagingLength) || averagingLength < 0 || averagingLength === 1) {
            throw new Error('averagingLength must be zero or an integer >= 2');
        }
        if (!Number.isFinite(highpassPeriod) || highpassPeriod < 5) {
            throw new Error('highpassPeriod must be finite and >= 5');
        }
        if (!Number.isFinite(smoothingPeriod) || smoothingPeriod < 2) {
            throw new Error('smoothingPeriod must be finite and >= 2');
        }
        const highpassAngle = (2 * Math.PI) / (Math.SQRT2 * highpassPeriod);
        const [sine, cosine] = coefficientSinCos(highpassAngle);
        const alpha = (cosine + sine - 1) / cosine;
        const pole = 1 - alpha;
        const smoothingAngle = (Math.SQRT2 * Math.PI) / smoothingPeriod;
        const decay = coefficientExp(-smoothingAngle);
        this.highpass0 = (1 - alpha / 2) * (1 - alpha / 2);
        this.highpass1 = 2 * pole;
        this.highpass2 = pole * pole;
        this.smoother2 = 2 * decay * coefficientSinCos(smoothingAngle)[1];
        this.smoother3 = -decay * decay;
        this.smoother1 = 1 - this.smoother2 - this.smoother3;
        if (!(pole > 0 && pole < 1 && decay > 0 && decay < 1 && this.smoother1 > 0)) {
            throw new Error('filter periods must yield stable coefficients');
        }

        this.required = maxPeriod + (averagingLength || maxPeriod);
        const binCount = maxPeriod - minPeriod + 1;
        this.lagSpan = maxPeriod - dftLagStart + 1;
        const coefficientCount = binCount * this.lagSpan;
        if (!Number.isSafeInteger(this.required * 8) || !Number.isSafeInteger(coefficientCount * 8)) {
            throw new Error(`${name} history or periodogram size is too large`);
        }
        this.cosines = new Float64Array(coefficientCount);
        this.sines = new Float64Array(coefficientCount);
        for (let i = 0; i < binCount; i++) {
            const period = minPeriod + i;
            for (let j = 0; j < this.lagSpan; j++) {
                const lag = dftLagStart + j;
                const [sineWeight, cosineWeight] = fourierSinCos((2 * Math.PI) * lag / period);
                this.sines[i * this.lagSpan + j] = sineWeight;
                this.cosines[i * this.lagSpan + j] = cosineWeight;
            }
        }
        this.history = new Float64Array(this.required);
        this.nextHistory = new Float64Array(this.required);
        this.correlations = new Float64Array(maxPeriod + 1);
        this.nextCorrelations = new Float64Array(maxPeriod + 1);
        this.power = new Float64Array(binCount);
        this.nextPower = new Float64Array(binCount);
        this.dominantCycle = minPeriod;
    }

    public reset(): void {
        this.history.fill(0);
        this.correlations.fill(0);
        this.power.fill(0);
        this.price1 = this.price2 = this.high1 = this.high2 = 0;
        this.maximum = 0;
        this.dominantCycle = this.minPeriod;
    }

    /** Returns an independent snapshot of the most recently committed calculation. */
    public state(): CycleState {
        const maximum = this.maximum;
        return {
            highPass: this.high1,
            filtered: this.history[0],
            correlations: this.correlations.slice(),
            smoothedPower: this.power.slice(),
            normalizedPower: this.power.map(power => maximum > 0 ? power / maximum : 0),
            normalizationMaximum: maximum,
            dominantCycle: this.dominantCycle,
            hasCycle: maximum > 0,
        };
    }

    public smooth(value: number, previousValue: number, output1: number, output2: number): number {
        return this.smoother1 * (value + previousValue) / 2 + this.smoother2 * output1 + this.smoother3 * output2;
    }

    /** Exposes a staged sample and its newest-first scratch history. */
    public prepare(sample: number): Candidate {
        const high = this.highpass0 * (sample - 2 * this.price1 + this.price2)
            + this.highpass1 * this.high1 - this.highpass2 * this.high2;
        const filtered = this.smooth(high, this.high1, this.history[0], this.history[1]);
        if (!Number.isFinite(high) || !Number.isFinite(filtered)) {
            throw new Error('roofing arithmetic overflowed');
        }
        const history = this.nextHistory;
        history[0] = filtered;
        history.set(this.history.subarray(0, -1), 1);

        const [maximum, dominantCycle] = this.estimateCycle(history);
        return { history, high, maximum, dominantCycle };
    }

    /** Advances the histories after the caller has verified its downstream calculation. */
    public commit(sample: number, { history, high, maximum, dominantCycle }: Candidate): void {
        this.nextHistory = this.history;
        this.history = history;
        [this.correlations, this.nextCorrelations] = [this.nextCorrelations, this.correlations];
        [this.power, this.nextPower] = [this.nextPower, this.power];
        this.price2 = this.price1;
        this.price1 = sample;
        this.high2 = this.high1;
        this.high1 = high;
        this.maximum = maximum;
        this.dominantCycle = dominantCycle;
    }

    private estimateCycle(history: Float64Array): [number, number] {
        const correlations = this.nextCorrelations;
        for (let lag = 0; lag < correlations.length; lag++) {
            const length = this.averagingLength || lag;
            let sx = 0, sy = 0, sxx = 0, sxy = 0, syy = 0;
            for (let j = 0; j < length; j++) {
                const x = history[j], y = history[lag + j];
                sx += x;
                sy += y;
                sxx += x * x;
                sxy += x * y;
                syy += y * y;
            }
            const denominator = (length * sxx - sx * sx) * (length * syy - sy * sy);
            if (!Number.isFinite(sx) || !Number.isFinite(sy) || !Number.isFinite(sxx)
                || !Number.isFinite(sxy) || !Number.isFinite(syy) || !Number.isFinite(denominator)) {
                throw new Error('Pearson arithmetic overflowed');
            }
            const correlation = denominator > 0
                ? (length * sxy - sx * sy) / Math.sqrt(denominator) : this.correlations[lag];
            if (!Number.isFinite(correlation)) {
                throw new Error('Pearson correlation overflowed');
            }
            correlations[lag] = correlation;
        }

        let maximum = this.periodogramDecay * this.maximum;
        for (let i = 0; i < this.power.length; i++) {
            let cosinePart = 0, sinePart = 0;
            for (let j = 0; j < this.lagSpan; j++) {
                const correlation = correlations[dftLagStart + j];
                cosinePart += correlation * this.cosines[i * this.lagSpan + j];
                sinePart += correlation * this.sines[i * this.lagSpan + j];
            }
            const squaredSum = cosinePart * cosinePart + sinePart * sinePart;
            // The Chapter 11 listing squares the Fourier power before smoothing it.
            const power = 0.2 * squaredSum * squaredSum + 0.8 * this.power[i];
            if (!Number.isFinite(power)) {
                throw new Error('periodogram arithmetic overflowed');
            }
            this.nextPower[i] = power;
            maximum = Math.max(maximum, power);
        }

        let weight = 0, weightedPeriod = 0;
        if (maximum !== 0) {
            for (let i = 0; i < this.nextPower.length; i++) {
                const normalized = this.nextPower[i] / maximum;
                if (normalized >= 0.5) {
                    weightedPeriod += (this.minPeriod + i) * normalized;
                    weight += normalized;
                }
            }
        }
        const dominantCycle = weight !== 0 ? weightedPeriod / weight : this.dominantCycle;
        if (!Number.isFinite(dominantCycle)) {
            throw new Error('dominant period arithmetic overflowed');
        }
        return [maximum, Math.min(this.maxPeriod, Math.max(this.minPeriod, dominantCycle))];
    }
}
