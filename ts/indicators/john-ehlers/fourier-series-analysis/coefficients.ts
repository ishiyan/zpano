/** Correctly rounds a coefficient cosine to binary64 at construction time.
 * The near-one bandwidth cosine amplifies one-ulp libm differences through its
 * reciprocal square root. All supported angles lie in [0, 6*pi/7].
 * Fixed-point Taylor arithmetic uses 256 fractional bits, with no dependencies.
 */
export function coefficientCosine(angle: number): number {
    const view = new DataView(new ArrayBuffer(8));
    view.setFloat64(0, angle);
    const bits = view.getBigUint64(0);
    const exponent = Number(bits >> 52n) - 1023;
    const mantissa = (bits & ((1n << 52n) - 1n)) | (1n << 52n);
    const shift = BigInt(exponent - 52 + 256);
    const x = shift >= 0n ? mantissa << shift : mantissa >> -shift;
    const scale = 1n << 256n;
    const xSquared = x * x / scale;
    let term = scale;
    let sum = scale;
    for (let i = 1n; i <= 48n; i++) {
        term = -term * xSquared / (scale * (2n * i - 1n) * (2n * i));
        sum += term;
    }
    return Number(sum) / Number(scale);
}
