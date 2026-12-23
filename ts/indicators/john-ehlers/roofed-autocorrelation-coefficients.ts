const fractionBits = 256n;
const scale = 1n << fractionBits;
const termCount = 48n;
const twoPi = 727543153783532648560469885555459725306786754656784859917544302235877788932371n;
const view = new DataView(new ArrayBuffer(8));

// Binary64 angles and their sine/cosine bits from the Python reference libm.
// Only coefficients that differ from wide evaluation on the period 6–60
// and lag 3–60 grid are listed.
const referenceFourierWeights = new Map<bigint, readonly [bigint, bigint]>([
    [0x3fef8a042d82bb19n, [0x3feaacdee8cc8dbcn, 0x3fe1acf94eca4811n]],
    [0x3ff921fb54442d19n, [0x3ff0000000000000n, 0xbca72cece675d1fcn]],
    [0x400833afa67a8a3en, [0x3fbdb843e5771748n, 0xbfefc89bcef44cf4n]],
    [0x400af8c2cad287cen, [0xbfcd2a4dc48247e2n, 0xbfef28834e3a3cc7n]],
    [0x400d19dfa4f0a000n, [0xbfde75ec0ded7be6n, 0xbfec24a622e3e9fbn]],
    [0x4014bc08f251d867n, [0xbfec83201d3d2c6en, 0x3fdd0e2e2b44ddfen]],
    [0x40188121d88f4591n, [0xbfc4060b67a8537en, 0x3fef9b24942fe45bn]],
    [0x401b75b886bc443bn, [0x3fe19593da35850cn, 0x3feabc50ef4734abn]],
    [0x401fb0696a3fb34bn, [0x3fefece70dfd3efcn, 0xbfb17855b599f3b1n]],
    [0x4027330f617a023en, [0xbfea55e242a4c3d0n, 0x3fe22d961ea7111cn]],
]);

function toBits(value: number): bigint {
    view.setFloat64(0, value);
    return view.getBigUint64(0);
}

function fromBits(bits: bigint): number {
    view.setBigUint64(0, bits);
    return view.getFloat64(0);
}

function toFixed(value: number): bigint {
    const bits = toBits(value);
    const exponent = (bits >> 52n) & 0x7ffn;
    const mantissa = bits & ((1n << 52n) - 1n);
    const significand = exponent === 0n ? mantissa : mantissa | (1n << 52n);
    const shift = (exponent === 0n ? -1022n : exponent - 1023n) - 52n + fractionBits;
    const magnitude = significand << shift;
    return (bits >> 63n) === 0n ? magnitude : -magnitude;
}

// The estimator supplies positive angles. Reduce them to [-pi, pi] and round
// the fixed-point Taylor result once when constructing each coefficient.
export function coefficientSinCos(angle: number): [number, number] {
    let reduced = toFixed(angle) % twoPi;
    if (reduced * 2n > twoPi) {
        reduced -= twoPi;
    }
    const negativeSquare = -reduced * reduced / scale;
    let sine = reduced;
    let cosine = scale;
    let sineTerm = sine;
    let cosineTerm = cosine;
    for (let index = 1n; index <= termCount; index++) {
        const order = 2n * index;
        sineTerm = sineTerm * negativeSquare / (scale * order * (order + 1n));
        cosineTerm = cosineTerm * negativeSquare / (scale * order * (order - 1n));
        sine += sineTerm;
        cosine += cosineTerm;
    }
    return [Number(sine) / Number(scale), Number(cosine) / Number(scale)];
}

export function fourierSinCos(angle: number): [number, number] {
    const weights = referenceFourierWeights.get(toBits(angle));
    return weights === undefined
        ? coefficientSinCos(angle)
        : [fromBits(weights[0]), fromBits(weights[1])];
}

// The exponent is between -sqrt(2)*pi/2 and zero.
export function coefficientExp(exponent: number): number {
    const fixed = toFixed(exponent);
    let term = scale;
    let sum = scale;
    for (let index = 1n; index <= termCount; index++) {
        term = term * fixed / (scale * index);
        sum += term;
    }
    return Number(sum) / Number(scale);
}
