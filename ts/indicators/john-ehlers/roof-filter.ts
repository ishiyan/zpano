const TWO_PI = 2.0 * Math.PI;
const SQRT_TWO = Math.SQRT2;

export function validateRealAtLeast(value: unknown, name: string, minimum: number): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < minimum) {
        throw new Error(`${name} must be a finite real >= ${minimum}`);
    }
    return value;
}

/** Shared zero-seeded two-pole roofing stage. */
export class RoofFilter {
    private readonly hp0: number;
    private readonly hp1: number;
    private readonly hp2: number;
    private readonly ss1: number;
    private readonly ss2: number;
    private readonly ss3: number;

    private x1 = 0.0;
    private x2 = 0.0;
    private h1 = 0.0;
    private h2 = 0.0;
    private f1 = 0.0;
    private f2 = 0.0;

    public constructor(highpassPeriod: number, smoothingPeriod: number, swami = false, highpassAngleMultiplier = 1.0) {
        const hp = validateRealAtLeast(highpassPeriod, 'highpassPeriod', swami ? 2.0 : 5.0);
        const lp = validateRealAtLeast(smoothingPeriod, 'smoothingPeriod', 2.0);
        let alpha: number;
        if (swami) {
            if (hp <= lp) {
                throw new Error('highpassPeriod must exceed smoothingPeriod');
            }
            const angle = highpassAngleMultiplier * SQRT_TWO * Math.PI / hp;
            if (!(angle > 0 && angle < Math.PI)) {
                throw new Error('high-pass angle must be strictly between zero and pi');
            }
            const tangent = Math.tan(angle / 2);
            alpha = 2 * tangent / (1 + tangent);
        } else {
            const angle = TWO_PI / (SQRT_TWO * hp);
            const cosine = Math.cos(angle);
            alpha = (cosine + Math.sin(angle) - 1.0) / cosine;
        }
        const pole = 1.0 - alpha;
        const stablePole = swami ? Math.abs(pole) < 1 : pole > 0 && pole < 1;
        const attenuation = Math.exp((-SQRT_TWO * Math.PI) / lp);
        this.hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
        this.hp1 = 2.0 * pole;
        this.hp2 = pole * pole;
        this.ss2 = 2.0 * attenuation * Math.cos((SQRT_TWO * Math.PI) / lp);
        this.ss3 = -attenuation * attenuation;
        this.ss1 = 1.0 - this.ss2 - this.ss3;
        if (
            !(stablePole && attenuation > 0.0 && attenuation < 1.0 && this.ss1 > 0.0) ||
            !Number.isFinite(this.hp0) ||
            !Number.isFinite(this.hp1) ||
            !Number.isFinite(this.hp2) ||
            !Number.isFinite(this.ss1) ||
            !Number.isFinite(this.ss2) ||
            !Number.isFinite(this.ss3)
        ) {
            throw new Error('periods must produce finite resolvable stable coefficients');
        }
    }

    public reset(): void {
        this.x1 = 0.0;
        this.x2 = 0.0;
        this.h1 = 0.0;
        this.h2 = 0.0;
        this.f1 = 0.0;
        this.f2 = 0.0;
    }

    public candidate(price: number): { readonly high: number; readonly filtered: number } {
        const high =
            this.hp0 * (price - 2.0 * this.x1 + this.x2) +
            this.hp1 * this.h1 -
            this.hp2 * this.h2;
        const filtered = this.smooth(high, this.h1, this.f1, this.f2);
        if (!Number.isFinite(high) || !Number.isFinite(filtered)) {
            throw new Error('roofing arithmetic overflowed');
        }
        return { high, filtered };
    }

    /** Applies the same coefficients used by the roofing stage. */
    public smooth(value: number, previousValue: number, output1: number, output2: number): number {
        return (this.ss1 * (value + previousValue)) / 2.0 + this.ss2 * output1 + this.ss3 * output2;
    }

    public get highPass(): number { return this.h1; }
    public get filtered(): number { return this.f1; }

    public commit(price: number, high: number, filtered: number): void {
        this.x2 = this.x1;
        this.x1 = price;
        this.h2 = this.h1;
        this.h1 = high;
        this.f2 = this.f1;
        this.f1 = filtered;
    }
}
