'use strict';

(function(root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory();
  } else {
    root.SyntheticData = factory();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function() {
  const PI = Math.PI;
  const TWO_PI = 2 * PI;

  const ENTITY_KINDS = ['bar', 'quote', 'trade', 'scalar'];

  const GENERATOR_KINDS = [
    'chirp',
    'fbm',
    'gbm',
    'step',
    'square',
    'sawtooth',
    'sinusoid',
    'multiSinusoid',
  ];

  const CHIRP_SWEEPS = [
    'linearPeriod',
    'linearFrequency',
    'quadraticPeriod',
    'quadraticFrequency',
    'logarithmicPeriod',
    'logarithmicFrequency',
  ];

  const FBM_ALGORITHMS = ['hosking', 'circulant'];
  const SAWTOOTH_SHAPES = ['linear', 'quadratic', 'logarithmic'];
  const OHLCV_MODES = ['midFraction', 'continuous'];

  const TIME_GRANULARITIES = [
    'day1',
    'week1',
    'month1',
    'hour4',
    'hour1',
    'minute30',
    'minute15',
    'minute5',
    'minute1',
    'second1',
  ];

  const BUSINESS_DAY_CALENDARS = [
    'weekendsOnly',
    'noHolidays',
    'target',
    'unitedStates',
  ];

  /* -------------------------------------------------------------------------
   * Deterministic Seeded Random Number Generators
   * ----------------------------------------------------------------------- */

  /** Mulberry32 deterministic uniform PRNG returning values in [0, 1). */
  function createUniformRng(seed) {
    let state = (Number(seed) >>> 0);
    return function nextUniform() {
      state = (state + 0x6d2b79f5) >>> 0;
      let t = state;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  /** Polar Box-Muller standard Gaussian PRNG N(0, 1) backed by Mulberry32. */
  function createNormalRng(seed) {
    const uniform = createUniformRng(seed);
    let hasSpare = false;
    let spare = 0;

    return function nextNormal() {
      if (hasSpare) {
        hasSpare = false;
        return spare;
      }
      let u = 0;
      let v = 0;
      let s = 0;
      do {
        u = 2 * uniform() - 1;
        v = 2 * uniform() - 1;
        s = u * u + v * v;
      } while (s >= 1 || s === 0);
      const mul = Math.sqrt((-2 * Math.log(s)) / s);
      spare = v * mul;
      hasSpare = true;
      return u * mul;
    };
  }

  /* -------------------------------------------------------------------------
   * Radix-2 Iterative FFT (for Davies-Harte Circulant fBm)
   * ----------------------------------------------------------------------- */

  function nextPowerOfTwo(n) {
    let p = 1;
    while (p < n) {
      p <<= 1;
    }
    return p;
  }

  function radix2Fft(real, imag, inverse) {
    const n = real.length;
    for (let i = 1, j = 0; i < n; i++) {
      let bit = n >> 1;
      for (; j & bit; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      if (i < j) {
        const tr = real[i];
        real[i] = real[j];
        real[j] = tr;
        const ti = imag[i];
        imag[i] = imag[j];
        imag[j] = ti;
      }
    }

    for (let len = 2; len <= n; len <<= 1) {
      const ang = ((inverse ? 2 : -2) * PI) / len;
      const wlenRe = Math.cos(ang);
      const wlenIm = Math.sin(ang);
      const half = len >> 1;
      for (let i = 0; i < n; i += len) {
        let wRe = 1;
        let wIm = 0;
        for (let j = 0; j < half; j++) {
          const uRe = real[i + j];
          const uIm = imag[i + j];
          const idx = i + j + half;
          const vRe = real[idx] * wRe - imag[idx] * wIm;
          const vIm = real[idx] * wIm + imag[idx] * wRe;
          real[i + j] = uRe + vRe;
          imag[i + j] = uIm + vIm;
          real[idx] = uRe - vRe;
          imag[idx] = uIm - vIm;
          const nextWRe = wRe * wlenRe - wIm * wlenIm;
          wIm = wRe * wlenIm + wIm * wlenRe;
          wRe = nextWRe;
        }
      }
    }

    if (inverse) {
      for (let i = 0; i < n; i++) {
        real[i] /= n;
        imag[i] /= n;
      }
    }
  }

  /* -------------------------------------------------------------------------
   * ChirpGenerator (ported from projects/mb/src/lib/data/generators/chirp/)
   * ----------------------------------------------------------------------- */

  function sweepShortName(chirpSweep) {
    switch (chirpSweep) {
      case 'linearPeriod': return 'linPer';
      case 'linearFrequency': return 'linFreq';
      case 'quadraticPeriod': return 'quadPer';
      case 'quadraticFrequency': return 'quadFreq';
      case 'logarithmicPeriod': return 'logPer';
      case 'logarithmicFrequency': return 'logFreq';
      default: throw new Error(`Unknown chirp sweep ${chirpSweep}`);
    }
  }

  class ChirpGenerator {
    constructor(
      sweep = 'linearPeriod',
      sweepSamples = 128,
      initialPeriod = 128,
      finalPeriod = 16,
      phaseInPi = 0.0,
      amplitude = 100.0,
      minimum = 10.0,
      biDirectional = true,
      noiseRatio = 0.0
    ) {
      if (sweepSamples < 2) {
        throw new Error(`The number of samples ${sweepSamples} in chirp sweep should be >= 2`);
      }
      if (initialPeriod < 2) {
        throw new Error(`The initial period ${initialPeriod} in chirp sweep should be >= 2`);
      }
      if (finalPeriod < 2) {
        throw new Error(`The final period ${finalPeriod} in chirp sweep should be >= 2`);
      }
      this.sweepSamples = sweepSamples;
      this.sweepSamplesMinusOne = sweepSamples - 1;
      this.sampleAmplitude = amplitude;
      this.sampleMinimum = minimum;
      this.summand = minimum + amplitude;
      this.initialPeriod = initialPeriod;
      this.instantPeriod = initialPeriod;
      this.initialFrequency = TWO_PI / initialPeriod;
      this.instantFrequency = this.initialFrequency;
      this.finalPeriod = finalPeriod;
      this.finalFrequency = TWO_PI / finalPeriod;
      this.chirpSweep = sweep;
      this.isBiDirectional = Boolean(biDirectional);
      this.phaseInPi = phaseInPi;
      this.phase = PI * phaseInPi;
      this.angle = this.phase;
      this.noiseRatio = noiseRatio;
      this.directionForward = true;
      this.currentSample = 0;
      this.ratio = this.calculateRatio(sweep);

      const cAmplitude = formatCompactNumber(this.sampleAmplitude);
      const cInitialPeriod = formatCompactNumber(this.initialPeriod);
      const cFinalPeriod = formatCompactNumber(this.finalPeriod);
      const cChirpSweep = sweepShortName(this.chirpSweep);
      const cChirpSweepSamples = this.sweepSamples.toFixed(0);
      let moniker = `${cAmplitude}\u2219chirp(${cChirpSweep}, ${cChirpSweepSamples}, ${cInitialPeriod} \u279c ${cFinalPeriod}`;

      const delta = 0.00005;
      if (Math.abs(this.phaseInPi) > delta) {
        moniker = `${moniker}, ${this.phaseInPi.toFixed(2)}\u2219\u03c0`;
      }
      moniker += this.isBiDirectional ? ', bidir)' : ')';

      if (Math.abs(this.sampleMinimum) > delta) {
        moniker = `${formatCompactNumber(this.sampleMinimum)} + ${moniker}`;
      }
      if (this.noiseRatio > delta) {
        moniker = `${moniker} + noise(${this.noiseRatio.toFixed(2)})`;
      }
      this.moniker = moniker;
    }

    reset() {
      this.angle = this.phase;
      this.instantFrequency = this.initialFrequency;
      this.instantPeriod = this.initialPeriod;
      this.directionForward = true;
      this.currentSample = 0;
    }

    nextSample() {
      this.currentSample++;
      if (this.currentSample > this.sweepSamples) {
        this.currentSample = 1;
        if (this.isBiDirectional) {
          this.directionForward = !this.directionForward;
        }
      }
      if (this.isBiDirectional) {
        this.instantFrequency = this.directionForward
          ? this.nextFrequencyForward()
          : this.nextFrequencyBackward();
      } else {
        this.instantFrequency = this.nextFrequencyForward();
      }

      this.angle += this.instantFrequency;
      if (this.angle > TWO_PI) {
        this.angle -= TWO_PI;
      } else if (this.angle < -TWO_PI) {
        this.angle += TWO_PI;
      }

      return this.summand + this.sampleAmplitude * Math.cos(this.angle);
    }

    calculateRatio(chirpSweep) {
      switch (chirpSweep) {
        case 'linearPeriod':
          return (this.finalPeriod - this.initialPeriod) / this.sweepSamplesMinusOne;
        case 'linearFrequency':
          return (this.finalFrequency - this.initialFrequency) / this.sweepSamplesMinusOne;
        case 'quadraticPeriod':
          return (this.finalPeriod - this.initialPeriod) / (this.sweepSamplesMinusOne * this.sweepSamplesMinusOne);
        case 'quadraticFrequency':
          return (this.finalFrequency - this.initialFrequency) / (this.sweepSamplesMinusOne * this.sweepSamplesMinusOne);
        case 'logarithmicPeriod':
          return this.finalPeriod / this.initialPeriod;
        case 'logarithmicFrequency':
          return this.finalFrequency / this.initialFrequency;
        default:
          throw new Error(`Unknown chirp sweep ${chirpSweep}`);
      }
    }

    nextFrequencyForward() {
      if (this.currentSample === 1) {
        this.instantPeriod = this.initialPeriod;
        this.instantFrequency = this.initialFrequency;
        return this.initialFrequency;
      }

      let n;
      switch (this.chirpSweep) {
        case 'linearPeriod':
          this.instantPeriod += this.ratio;
          return TWO_PI / this.instantPeriod;
        case 'linearFrequency':
          return this.instantFrequency + this.ratio;
        case 'quadraticPeriod':
          n = this.currentSample - 1;
          this.instantPeriod = this.initialPeriod + this.ratio * n * n;
          return TWO_PI / this.instantPeriod;
        case 'quadraticFrequency':
          n = this.currentSample - 1;
          return this.initialFrequency + this.ratio * n * n;
        case 'logarithmicPeriod':
          this.instantPeriod = this.initialPeriod * Math.pow(this.ratio, (this.currentSample - 1) / this.sweepSamplesMinusOne);
          return TWO_PI / this.instantPeriod;
        case 'logarithmicFrequency':
          return this.initialFrequency * Math.pow(this.ratio, (this.currentSample - 1) / this.sweepSamplesMinusOne);
      }
      return this.initialFrequency;
    }

    nextFrequencyBackward() {
      if (this.currentSample === 1) {
        this.instantPeriod = this.finalPeriod;
        this.instantFrequency = this.finalFrequency;
        return this.finalFrequency;
      }

      let n;
      switch (this.chirpSweep) {
        case 'linearPeriod':
          this.instantPeriod -= this.ratio;
          return TWO_PI / this.instantPeriod;
        case 'linearFrequency':
          return this.instantFrequency - this.ratio;
        case 'quadraticPeriod':
          n = this.sweepSamples - this.currentSample + 1;
          this.instantPeriod = this.initialPeriod + this.ratio * n * n;
          return TWO_PI / this.instantPeriod;
        case 'quadraticFrequency':
          n = this.sweepSamples - this.currentSample + 1;
          return this.initialFrequency + this.ratio * n * n;
        case 'logarithmicPeriod':
          this.instantPeriod = this.initialPeriod * Math.pow(this.ratio, (this.sweepSamples - this.currentSample + 1) / this.sweepSamplesMinusOne);
          return TWO_PI / this.instantPeriod;
        case 'logarithmicFrequency':
          return this.initialFrequency * Math.pow(this.ratio, (this.sweepSamples - this.currentSample + 1) / this.sweepSamplesMinusOne);
      }
      return this.finalFrequency;
    }
  }

  /* -------------------------------------------------------------------------
   * Fractional Brownian Motion (Hosking & Davies-Harte Circulant)
   * ----------------------------------------------------------------------- */

  function fgnAutocovariance(k, twoH) {
    if (k === 0) return 1;
    return 0.5 * (Math.pow(k + 1, twoH) - 2 * Math.pow(k, twoH) + Math.pow(Math.abs(k - 1), twoH));
  }

  /** Exact Hosking (1984) Durbin-Levinson fGn generator of length m >= 1. */
  function generateFgnHosking(m, hurst, seed) {
    const normal = createNormalRng(seed);
    const out = new Float64Array(m);
    if (m === 0) return out;

    const twoH = 2 * hurst;
    const cov = new Float64Array(m);
    for (let k = 0; k < m; k++) {
      cov[k] = fgnAutocovariance(k, twoH);
    }

    out[0] = normal();
    if (m === 1) return out;

    let phi = new Float64Array(m);
    let phiNext = new Float64Array(m);
    let sigmaSq = 1.0;

    for (let n = 1; n < m; n++) {
      let num = cov[n];
      for (let j = 1; j < n; j++) {
        num -= phi[j] * cov[n - j];
      }
      const v = sigmaSq > 1e-15 ? Math.max(-0.999999999, Math.min(0.999999999, num / sigmaSq)) : 0;
      phiNext[n] = v;
      for (let j = 1; j < n; j++) {
        phiNext[j] = phi[j] - v * phi[n - j];
      }
      sigmaSq = Math.max(0, sigmaSq * (1 - v * v));

      let mean = 0;
      for (let j = 1; j <= n; j++) {
        mean += phiNext[j] * out[n - j];
      }
      out[n] = mean + Math.sqrt(sigmaSq) * normal();

      const tmp = phi;
      phi = phiNext;
      phiNext = tmp;
    }

    return out;
  }

  /** Exact Davies-Harte (1987) circulant embedding fGn generator of length m >= 1. */
  function generateFgnCirculant(m, hurst, seed) {
    const normal = createNormalRng(seed);
    const out = new Float64Array(m);
    if (m === 0) return out;
    if (m === 1) {
      out[0] = normal();
      return out;
    }

    const twoH = 2 * hurst;
    const fftSize = nextPowerOfTwo(2 * m);
    const half = fftSize >> 1;

    const eigRe = new Float64Array(fftSize);
    const eigIm = new Float64Array(fftSize);
    eigRe[0] = 1;
    for (let k = 1; k <= half; k++) {
      const c = fgnAutocovariance(k, twoH);
      eigRe[k] = c;
      if (k < half) {
        eigRe[fftSize - k] = c;
      }
    }
    radix2Fft(eigRe, eigIm, false);

    const wRe = new Float64Array(fftSize);
    const wIm = new Float64Array(fftSize);

    wRe[0] = Math.sqrt(Math.max(0, eigRe[0])) * normal();
    wRe[half] = Math.sqrt(Math.max(0, eigRe[half])) * normal();

    for (let k = 1; k < half; k++) {
      const scale = Math.sqrt(Math.max(0, eigRe[k]) * 0.5);
      const u = normal();
      const v = normal();
      wRe[k] = scale * u;
      wIm[k] = scale * v;
      wRe[fftSize - k] = scale * u;
      wIm[fftSize - k] = -scale * v;
    }

    radix2Fft(wRe, wIm, false);
    const norm = 1 / Math.sqrt(fftSize);
    for (let i = 0; i < m; i++) {
      out[i] = wRe[i] * norm;
    }

    return out;
  }

  function normalizeRange(arr, minTarget, amplitude) {
    const n = arr.length;
    const out = new Float64Array(n);
    if (n === 0) return out;
    let lo = Infinity;
    let hi = -Infinity;
    for (let i = 0; i < n; i++) {
      const v = arr[i];
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    const span = hi - lo;
    if (span <= 1e-15) {
      const mid = minTarget + amplitude * 0.5;
      out.fill(mid);
      return out;
    }
    const scale = amplitude / span;
    for (let i = 0; i < n; i++) {
      out[i] = minTarget + (arr[i] - lo) * scale;
    }
    return out;
  }

  function generateFbmPath(length, params) {
    const len = Math.max(2, Math.floor(length));
    const hurst = clamp(Number(params.hurstExponent) || 0.63, 0.01, 0.99);
    const amplitude = Math.max(1e-9, Number(params.amplitude) || 100);
    const minimalValue = numOr(params.minimalValue, 10);
    const seed = numOr(params.seed, 123456789);
    const algo = params.algorithm === 'circulant' ? 'circulant' : 'hosking';

    const fgn = algo === 'circulant'
      ? generateFgnCirculant(len - 1, hurst, seed)
      : generateFgnHosking(len - 1, hurst, seed);

    const raw = new Float64Array(len);
    raw[0] = 0;
    for (let i = 1; i < len; i++) {
      raw[i] = raw[i - 1] + fgn[i - 1];
    }

    if (params.normalize !== false) {
      return normalizeRange(raw, minimalValue, amplitude);
    }

    const scale = amplitude * Math.pow(len, -hurst);
    const base = minimalValue + amplitude * 0.5;
    const out = new Float64Array(len);
    for (let i = 0; i < len; i++) {
      out[i] = base + scale * raw[i];
    }
    return out;
  }

  /* -------------------------------------------------------------------------
   * Geometric Brownian Motion
   * ----------------------------------------------------------------------- */

  function generateGbmPath(length, params) {
    const len = Math.max(2, Math.floor(length));
    const amplitude = Math.max(1e-9, Number(params.amplitude) || 100);
    const minimalValue = numOr(params.minimalValue, 10);
    const drift = numOr(params.drift, 0.05);
    const volatility = Math.max(0, numOr(params.volatility, 0.2));
    const seed = numOr(params.seed, 123456789);

    const normal = createNormalRng(seed);
    const dt = 1 / Math.max(1, len - 1);
    const driftStep = (drift - 0.5 * volatility * volatility) * dt;
    const volStep = volatility * Math.sqrt(dt);

    const raw = new Float64Array(len);
    const s0 = Math.max(1e-6, minimalValue + amplitude * 0.5);
    raw[0] = s0;
    for (let i = 1; i < len; i++) {
      raw[i] = raw[i - 1] * Math.exp(driftStep + volStep * normal());
    }

    if (params.normalize !== false) {
      return normalizeRange(raw, minimalValue, amplitude);
    }
    return raw;
  }

  /* -------------------------------------------------------------------------
   * Waveform Mid-Series Builders (All 8 Generators)
   * ----------------------------------------------------------------------- */

  function numOr(val, fallback) {
    if (val === "" || val === null || val === undefined) return fallback;
    const n = Number(val);
    return Number.isFinite(n) ? n : fallback;
  }

  function clamp(value, min, max) {
    return Math.min(max, Math.max(min, value));
  }

  function formatCompactNumber(num) {
    if (!Number.isFinite(num)) return '0';
    const rounded = Math.round(num * 10000) / 10000;
    if (Math.abs(rounded - Math.round(rounded)) < 1e-9) {
      return String(Math.round(rounded));
    }
    return String(rounded);
  }

  function generateMidSeries(cfg) {
    const sampleCount = Math.max(4, Math.floor(Number(cfg.sampleCount) || 256));
    const wf = cfg.waveform || {};
    const offsetSamples = Math.max(0, Math.floor(Number(wf.offsetSamples) || 0));
    const waveformSamples = Math.max(2, Math.floor(Number(wf.waveformSamples) || 128));
    const repetitionsCount = Math.max(0, Math.floor(Number(wf.repetitionsCount) || 0));
    const noiseRatio = clamp(Number(wf.noiseAmplitudeFraction) || 0, 0, 1);

    const mids = new Float64Array(sampleCount);
    let moniker = '';
    const kind = cfg.generatorKind || 'chirp';

    if (kind === 'chirp') {
      const p = cfg.chirp || {};
      const sweep = CHIRP_SWEEPS.includes(p.chirpSweep) ? p.chirpSweep : 'linearPeriod';
      const sweepSamples = Math.max(2, Math.floor(Number(p.chirpSweepSamples) || 128));
      const initialPeriod = Math.max(2, Number(p.initialPeriod) || 128);
      const finalPeriod = Math.max(2, Number(p.finalPeriod) || 16);
      const phaseInPi = clamp(Number(p.phaseInPi) || 0, -1, 1);
      const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
      const minimalValue = numOr(p.minimalValue, 10);
      const isBiDirectional = Boolean(p.isBiDirectional);
      const warmUpPeriods = Math.max(0, Number(p.warmUpPeriods) || 0);
      const warmUpCount = warmUpPeriods > 0 ? Math.round(initialPeriod * warmUpPeriods) : 0;

      const gen = new ChirpGenerator(
        sweep, sweepSamples, initialPeriod, finalPeriod,
        phaseInPi, amplitude, minimalValue, isBiDirectional, noiseRatio
      );
      moniker = gen.moniker;
      if (warmUpPeriods > 0) {
        moniker = `warmup(${formatCompactNumber(warmUpPeriods)}\u2219${formatCompactNumber(initialPeriod)}) + ${moniker}`;
      }

      const warmGen = warmUpCount > 0
        ? new ChirpGenerator(sweep, sweepSamples, initialPeriod, initialPeriod, phaseInPi, amplitude, minimalValue, true, 0)
        : null;

      const activeTotal = Math.max(1, sampleCount - offsetSamples);
      const maxActive = repetitionsCount > 0 ? warmUpCount + repetitionsCount * sweepSamples : Infinity;
      const seq = new Float64Array(activeTotal);
      let lastVal = minimalValue + amplitude;
      for (let k = 0; k < activeTotal; k++) {
        if (k < warmUpCount) {
          lastVal = warmGen.nextSample();
        } else if (k < maxActive) {
          lastVal = gen.nextSample();
        }
        seq[k] = lastVal;
      }

      const firstVal = seq[0];
      for (let i = 0; i < sampleCount; i++) {
        mids[i] = i < offsetSamples ? firstVal : seq[i - offsetSamples];
      }
      return { mids, moniker };
    }

    if (kind === 'fbm') {
      const p = cfg.fbm || {};
      const activeCount = Math.max(2, sampleCount - offsetSamples);
      const templateLen = repetitionsCount > 0 ? waveformSamples : activeCount;
      const path = generateFbmPath(templateLen, p);
      const firstVal = path[0];
      const maxActive = repetitionsCount > 0 ? repetitionsCount * templateLen : Infinity;
      let lastVal = firstVal;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = firstVal;
        } else {
          const k = i - offsetSamples;
          if (k < maxActive) {
            lastVal = path[k % templateLen];
          }
          mids[i] = lastVal;
        }
      }
      const h = (Number(p.hurstExponent) || 0.63).toFixed(2);
      const algo = p.algorithm === 'circulant' ? 'circulant' : 'hosking';
      const amp = formatCompactNumber(Number(p.amplitude) || 100);
      const minV = formatCompactNumber(numOr(p.minimalValue, 10));
      moniker = `${minV} + ${amp}\u2219fBm(H=${h}, ${algo}, seed=${Math.floor(Number(p.seed) || 0)})`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    if (kind === 'gbm') {
      const p = cfg.gbm || {};
      const activeCount = Math.max(2, sampleCount - offsetSamples);
      const templateLen = repetitionsCount > 0 ? waveformSamples : activeCount;
      const path = generateGbmPath(templateLen, p);
      const firstVal = path[0];
      const maxActive = repetitionsCount > 0 ? repetitionsCount * templateLen : Infinity;
      let lastVal = firstVal;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = firstVal;
        } else {
          const k = i - offsetSamples;
          if (k < maxActive) {
            lastVal = path[k % templateLen];
          }
          mids[i] = lastVal;
        }
      }
      const mu = (numOr(p.drift, 0.05)).toFixed(2);
      const sigma = (numOr(p.volatility, 0.2)).toFixed(2);
      const amp = formatCompactNumber(Number(p.amplitude) || 100);
      const minV = formatCompactNumber(numOr(p.minimalValue, 10));
      moniker = p.normalize !== false
        ? `${minV} + ${amp}\u2219gBm(\u03bc=${mu}, \u03c3=${sigma}, seed=${Math.floor(Number(p.seed) || 0)})`
        : `gBm(S0=${formatCompactNumber((Number(p.minimalValue) || 10) + (Number(p.amplitude) || 100) * 0.5)}, \u03bc=${mu}, \u03c3=${sigma}, seed=${Math.floor(Number(p.seed) || 0)})`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    if (kind === 'step') {
      const p = cfg.step || {};
      const value1 = numOr(p.value1, 10);
      const length1 = Math.max(1, Math.floor(numOr(p.length1, 64)));
      const value2 = numOr(p.value2, 100);
      const length2 = Math.max(1, Math.floor(numOr(p.length2, 192)));
      const cycleLen = length1 + length2;

      let lastVal = value1;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = value1;
        } else {
          const k = i - offsetSamples;
          if (repetitionsCount <= 1) {
            lastVal = k < length1 ? value1 : value2;
          } else if (k < repetitionsCount * cycleLen) {
            lastVal = (k % cycleLen) < length1 ? value1 : value2;
          }
          mids[i] = lastVal;
        }
      }
      moniker = `step(${formatCompactNumber(value1)}[${length1}] \u279c ${formatCompactNumber(value2)}[${length2}])`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    if (kind === 'square') {
      const p = cfg.square || {};
      const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
      const minimalValue = numOr(p.minimalValue, 10);
      const period = Math.max(2, Math.floor(Number(p.period) || 64));
      const dutyCycle = clamp(numOr(p.dutyCycle, 0.5), 0.05, 0.95);
      const highSamples = clamp(Math.round(period * dutyCycle), 1, period - 1);
      const highVal = minimalValue + amplitude;
      const lowVal = minimalValue;
      const maxActive = repetitionsCount > 0 ? repetitionsCount * period : Infinity;

      const firstVal = highVal;
      let lastVal = firstVal;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = firstVal;
        } else {
          const k = i - offsetSamples;
          if (k < maxActive) {
            lastVal = (k % period) < highSamples ? highVal : lowVal;
          }
          mids[i] = lastVal;
        }
      }
      const dutyText = Math.abs(dutyCycle - 0.5) > 0.005 ? `, duty=${dutyCycle.toFixed(2)}` : '';
      moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219square(\u03bb=${period}${dutyText})`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    if (kind === 'sawtooth') {
      const p = cfg.sawtooth || {};
      const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
      const minimalValue = numOr(p.minimalValue, 10);
      const shape = SAWTOOTH_SHAPES.includes(p.sawtoothShape) ? p.sawtoothShape : 'linear';
      const isBiDirectional = Boolean(p.isBiDirectional);
      const rampLen = waveformSamples;
      const cycleLen = isBiDirectional ? 2 * rampLen : rampLen;
      const maxActive = repetitionsCount > 0 ? repetitionsCount * cycleLen : Infinity;
      const logDenom = Math.log(rampLen);

      const evalShape = function(u) {
        if (shape === 'quadratic') return u * u;
        if (shape === 'logarithmic') return Math.log(1 + (rampLen - 1) * u) / logDenom;
        return u;
      };

      let lastVal = minimalValue;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = minimalValue;
        } else {
          const k = i - offsetSamples;
          if (k < maxActive) {
            const pos = k % cycleLen;
            const u = pos < rampLen
              ? pos / (rampLen - 1)
              : (2 * rampLen - 1 - pos) / (rampLen - 1);
            lastVal = minimalValue + amplitude * evalShape(u);
          }
          mids[i] = lastVal;
        }
      }
      moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219sawtooth(${shape}, L=${rampLen}${isBiDirectional ? ', bidir' : ''})`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    if (kind === 'sinusoid') {
      const p = cfg.sinusoid || {};
      const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
      const minimalValue = numOr(p.minimalValue, 10);
      const period = Math.max(2, Number(p.period) || 32);
      const phaseInPi = clamp(Number(p.phaseInPi) || 0, -1, 1);
      const omega = TWO_PI / period;
      const phase = phaseInPi * PI;
      const cycleLen = Math.max(2, Math.round(period));
      const maxActive = repetitionsCount > 0 ? repetitionsCount * cycleLen : Infinity;

      const evalAt = k => minimalValue + amplitude + amplitude * Math.cos(omega * k + phase);
      const firstVal = evalAt(0);
      let lastVal = firstVal;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = firstVal;
        } else {
          const k = i - offsetSamples;
          if (k < maxActive) {
            lastVal = evalAt(k);
          }
          mids[i] = lastVal;
        }
      }
      const phasePart = Math.abs(phaseInPi) > 0.00005 ? `, ${phaseInPi.toFixed(2)}\u2219\u03c0` : '';
      moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219cos(2\u03c0t/${formatCompactNumber(period)}${phasePart})`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    if (kind === 'multiSinusoid') {
      const p = cfg.multiSinusoid || {};
      const minimalValue = numOr(p.minimalValue, 10);
      const rawComponents = Array.isArray(p.components) && p.components.length > 0
        ? p.components
        : [{ amplitude: 60, period: 64, phaseInPi: 0 }];

      const components = rawComponents.map(c => ({
        amplitude: Math.max(1e-9, Number(c.amplitude) || 50),
        period: Math.max(2, Number(c.period) || 16),
        phaseInPi: clamp(Number(c.phaseInPi) || 0, -1, 1),
      }));

      const maxActive = repetitionsCount > 0 ? repetitionsCount * waveformSamples : Infinity;
      const evalAt = function(k) {
        let sum = minimalValue;
        for (let m = 0; m < components.length; m++) {
          const comp = components[m];
          sum += comp.amplitude * (1 + Math.cos((TWO_PI * k) / comp.period + comp.phaseInPi * PI));
        }
        return sum;
      };

      const firstVal = evalAt(0);
      let lastVal = firstVal;
      for (let i = 0; i < sampleCount; i++) {
        if (i < offsetSamples) {
          mids[i] = firstVal;
        } else {
          const k = i - offsetSamples;
          if (k < maxActive) {
            lastVal = evalAt(k);
          }
          mids[i] = lastVal;
        }
      }

      const parts = components.map(c => {
        const ph = Math.abs(c.phaseInPi) > 0.00005 ? `,${c.phaseInPi.toFixed(2)}\u03c0` : '';
        return `${formatCompactNumber(c.amplitude)}\u2219cos(2\u03c0t/${formatCompactNumber(c.period)}${ph})`;
      });
      moniker = `${formatCompactNumber(minimalValue)} + ${parts.join(' + ')}`;
      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
      return { mids, moniker };
    }

    throw new Error(`Unknown synthetic data generator kind: ${kind}`);
  }

  /* -------------------------------------------------------------------------
   * Business Day Calendars & Timestamp Generation (UTC)
   * ----------------------------------------------------------------------- */

  /** Anonymous Gregorian Computus returning [month (0-based), day] of Easter Sunday. */
  function easterSundayMonthDay(year) {
    const a = year % 19;
    const b = Math.floor(year / 100);
    const c = year % 100;
    const d = Math.floor(b / 4);
    const e = b % 4;
    const f = Math.floor((b + 8) / 25);
    const g = Math.floor((b - f + 1) / 3);
    const h = (19 * a + b - d - g + 15) % 30;
    const i = Math.floor(c / 4);
    const k = c % 4;
    const l = (32 + 2 * e + 2 * i - h - k) % 7;
    const m = Math.floor((a + 11 * h + 22 * l) / 451);
    const month = Math.floor((h + l - 7 * m + 114) / 31) - 1;
    const day = ((h + l - 7 * m + 114) % 31) + 1;
    return [month, day];
  }

  function dayKey(year, month0, day) {
    return year * 10000 + (month0 + 1) * 100 + day;
  }

  function nthWeekdayOfMonth(year, month0, weekday, nth) {
    const firstDow = new Date(Date.UTC(year, month0, 1)).getUTCDay();
    const offset = (weekday - firstDow + 7) % 7;
    return 1 + offset + (nth - 1) * 7;
  }

  function lastWeekdayOfMonth(year, month0, weekday) {
    const lastDate = new Date(Date.UTC(year, month0 + 1, 0));
    const lastDay = lastDate.getUTCDate();
    const lastDow = lastDate.getUTCDay();
    const back = (lastDow - weekday + 7) % 7;
    return lastDay - back;
  }

  function addObservedFixedHoliday(set, year, month0, day) {
    const dt = new Date(Date.UTC(year, month0, day));
    const dow = dt.getUTCDay();
    if (dow === 6) {
      const fri = new Date(Date.UTC(year, month0, day - 1));
      set.add(dayKey(fri.getUTCFullYear(), fri.getUTCMonth(), fri.getUTCDate()));
    } else if (dow === 0) {
      const mon = new Date(Date.UTC(year, month0, day + 1));
      set.add(dayKey(mon.getUTCFullYear(), mon.getUTCMonth(), mon.getUTCDate()));
    } else {
      set.add(dayKey(year, month0, day));
    }
  }

  const holidayCache = new Map();

  function getHolidaySet(calendar, year) {
    const cacheKey = `${calendar}:${year}`;
    const cached = holidayCache.get(cacheKey);
    if (cached) return cached;

    const set = new Set();
    if (calendar === 'target' || calendar === 'euronext') {
      set.add(dayKey(year, 0, 1));   // New Year's Day
      set.add(dayKey(year, 4, 1));   // Labour Day
      set.add(dayKey(year, 11, 25)); // Christmas Day
      set.add(dayKey(year, 11, 26)); // Boxing Day
      const [em, ed] = easterSundayMonthDay(year);
      const goodFriday = new Date(Date.UTC(year, em, ed - 2));
      const easterMonday = new Date(Date.UTC(year, em, ed + 1));
      set.add(dayKey(goodFriday.getUTCFullYear(), goodFriday.getUTCMonth(), goodFriday.getUTCDate()));
      set.add(dayKey(easterMonday.getUTCFullYear(), easterMonday.getUTCMonth(), easterMonday.getUTCDate()));
    } else if (calendar === 'unitedStates') {
      addObservedFixedHoliday(set, year, 0, 1);  // New Year's Day
      addObservedFixedHoliday(set, year + 1, 0, 1); // Dec 31 observed when Jan 1 is Saturday
      if (year >= 1998) {
        set.add(dayKey(year, 0, nthWeekdayOfMonth(year, 0, 1, 3))); // MLK Jr. Day
      }
      set.add(dayKey(year, 1, nthWeekdayOfMonth(year, 1, 1, 3)));   // Presidents' Day
      const [em, ed] = easterSundayMonthDay(year);
      const goodFriday = new Date(Date.UTC(year, em, ed - 2));
      set.add(dayKey(goodFriday.getUTCFullYear(), goodFriday.getUTCMonth(), goodFriday.getUTCDate()));
      set.add(dayKey(year, 4, lastWeekdayOfMonth(year, 4, 1)));     // Memorial Day
      if (year >= 2022) {
        addObservedFixedHoliday(set, year, 5, 19);                  // Juneteenth
      }
      addObservedFixedHoliday(set, year, 6, 4);                     // Independence Day
      set.add(dayKey(year, 8, nthWeekdayOfMonth(year, 8, 1, 1)));   // Labor Day
      set.add(dayKey(year, 10, nthWeekdayOfMonth(year, 10, 4, 4))); // Thanksgiving Day
      addObservedFixedHoliday(set, year, 11, 25);                   // Christmas Day
    }

    holidayCache.set(cacheKey, set);
    return set;
  }

  function isBusinessDayUtc(date, calendar) {
    if (calendar === 'noHolidays') return true;
    const dow = date.getUTCDay();
    if (dow === 0 || dow === 6) return false;
    if (calendar === 'weekendsOnly' || !calendar) return true;
    const y = date.getUTCFullYear();
    const key = dayKey(y, date.getUTCMonth(), date.getUTCDate());
    return !getHolidaySet(calendar, y).has(key);
  }

  function snapToBusinessDayUtc(date, calendar) {
    const d = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()));
    let guard = 0;
    while (!isBusinessDayUtc(d, calendar) && guard < 366) {
      d.setUTCDate(d.getUTCDate() + 1);
      guard++;
    }
    return d;
  }

  function nextBusinessDayUtc(date, calendar) {
    const d = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate() + 1));
    return snapToBusinessDayUtc(d, calendar);
  }

  function parseStartDateUtc(raw) {
    if (raw instanceof Date && !isNaN(+raw)) {
      return new Date(Date.UTC(raw.getUTCFullYear(), raw.getUTCMonth(), raw.getUTCDate()));
    }
    if (typeof raw === 'string') {
      const m = raw.trim().match(/^(\d{4})[-/](\d{2})[-/](\d{2})$/);
      if (m) {
        return new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3])));
      }
    }
    return new Date(Date.UTC(2025, 0, 2));
  }

  function parseSessionTimeSeconds(raw, fallbackSeconds) {
    if (typeof raw !== 'string') return fallbackSeconds;
    const m = raw.trim().match(/^(\d{1,2}):(\d{2})(?::(\d{2}))?$/);
    if (!m) return fallbackSeconds;
    const hh = clamp(Number(m[1]), 0, 23);
    const mm = clamp(Number(m[2]), 0, 59);
    const ss = m[3] !== undefined ? clamp(Number(m[3]), 0, 59) : 0;
    return hh * 3600 + mm * 60 + ss;
  }

  function isIntradayGranularity(granularity) {
    return (
      granularity === 'hour4' ||
      granularity === 'hour1' ||
      granularity === 'minute30' ||
      granularity === 'minute15' ||
      granularity === 'minute5' ||
      granularity === 'minute1' ||
      granularity === 'second1'
    );
  }

  function intradayStepSeconds(granularity) {
    switch (granularity) {
      case 'hour4': return 14400;
      case 'hour1': return 3600;
      case 'minute30': return 1800;
      case 'minute15': return 900;
      case 'minute5': return 300;
      case 'minute1': return 60;
      case 'second1': return 1;
      default: return 3600;
    }
  }

  function generateTimestamps(sampleCount, timeParams) {
    const tp = timeParams || {};
    const granularity = TIME_GRANULARITIES.includes(tp.timeGranularity) ? tp.timeGranularity : 'day1';
    const calendar = BUSINESS_DAY_CALENDARS.includes(tp.businessDayCalendar) ? tp.businessDayCalendar : 'weekendsOnly';
    const baseDate = snapToBusinessDayUtc(parseStartDateUtc(tp.startDate), calendar);

    const times = new Array(sampleCount);

    if (!isIntradayGranularity(granularity)) {
      let cur = baseDate;
      for (let i = 0; i < sampleCount; i++) {
        times[i] = new Date(cur.getTime());
        if (granularity === 'day1') {
          cur = nextBusinessDayUtc(cur, calendar);
        } else if (granularity === 'week1') {
          const nextWeek = new Date(Date.UTC(cur.getUTCFullYear(), cur.getUTCMonth(), cur.getUTCDate() + 7));
          cur = snapToBusinessDayUtc(nextWeek, calendar);
        } else if (granularity === 'month1') {
          const nextMonth = new Date(Date.UTC(cur.getUTCFullYear(), cur.getUTCMonth() + 1, cur.getUTCDate()));
          cur = snapToBusinessDayUtc(nextMonth, calendar);
        }
      }
      return times;
    }

    const stepSec = intradayStepSeconds(granularity);
    let sessionStart = parseSessionTimeSeconds(tp.sessionStartTime, 9 * 3600);
    let sessionEnd = parseSessionTimeSeconds(tp.sessionEndTime, 18 * 3600);
    if (sessionEnd <= sessionStart) {
      sessionStart = 0;
      sessionEnd = 86400;
    }
    // Ensure at least one step fits inside a session.
    if (sessionEnd - sessionStart <= 0) {
      sessionEnd = sessionStart + stepSec;
    }

    let day = baseDate;
    let secOfDay = sessionStart;
    for (let i = 0; i < sampleCount; i++) {
      times[i] = new Date(day.getTime() + secOfDay * 1000);
      secOfDay += stepSec;
      if (secOfDay >= sessionEnd || secOfDay >= 86400) {
        day = nextBusinessDayUtc(day, calendar);
        secOfDay = sessionStart;
      }
    }
    return times;
  }

  /* -------------------------------------------------------------------------
   * Noise Application & Temporal Entity Synthesis
   * ----------------------------------------------------------------------- */

  function applyNoise(mids, waveformParams) {
    const wf = waveformParams || {};
    const noiseRatio = clamp(Number(wf.noiseAmplitudeFraction) || 0, 0, 1);
    const n = mids.length;
    const samples = new Float64Array(n);
    if (noiseRatio <= 0) {
      samples.set(mids);
      return samples;
    }
    const seed = numOr(wf.noiseSeed, 12345678);
    const uniform = createUniformRng(seed);
    for (let i = 0; i < n; i++) {
      const m = mids[i];
      samples[i] = m + m * noiseRatio * (2 * uniform() - 1);
    }
    return samples;
  }

  function buildEntities(entityKind, times, samples, cfg) {
    const n = samples.length;
    const out = new Array(n);

    if (entityKind === 'bar') {
      const op = cfg.ohlcv || {};
      const rhoS = clamp(numOr(op.candlestickShadowFraction, 0.03), 0, 1);
      const rhoB = clamp(numOr(op.candlestickBodyFraction, 0.01), 0, rhoS);
      const volume = Math.max(0, numOr(op.volume, 100));
      const mode = op.mode === 'continuous' ? 'continuous' : 'midFraction';

      let prevClose = samples[0];
      for (let i = 0; i < n; i++) {
        const x = samples[i];
        const absX = Math.abs(x);
        const deltaS = absX * rhoS;

        if (mode === 'continuous') {
          let open;
          if (i === 0) {
            const initDir = n > 1 && samples[1] < x ? -1 : 1;
            open = x - initDir * absX * rhoB;
          } else {
            open = prevClose;
          }
          const close = x;
          const high = Math.max(open, close) + deltaS;
          const low = Math.min(open, close) - deltaS;
          prevClose = close;
          out[i] = { time: times[i], open, high, low, close, volume };
        } else {
          let dir = 0;
          if (rhoB > 0) {
            if (i === 0) {
              dir = n > 1 && samples[1] < x ? -1 : 1;
            } else {
              dir = x >= samples[i - 1] ? 1 : -1;
            }
          }
          const deltaB = absX * rhoB;
          const open = x - dir * deltaB;
          const close = x + dir * deltaB;
          const high = Math.max(open, close, x + deltaS);
          const low = Math.min(open, close, x - deltaS);
          out[i] = { time: times[i], open, high, low, close, volume };
        }
      }
      return out;
    }

    if (entityKind === 'quote') {
      const qp = cfg.quote || {};
      const rhoS = clamp(numOr(qp.spreadFraction, 0.02), 0, 1);
      const askSize = Math.max(0, numOr(qp.askSize, 100));
      const bidSize = Math.max(0, numOr(qp.bidSize, 100));
      for (let i = 0; i < n; i++) {
        const x = samples[i];
        const delta = Math.abs(x) * rhoS;
        out[i] = {
          time: times[i],
          askPrice: x + delta,
          bidPrice: x - delta,
          askSize,
          bidSize,
        };
      }
      return out;
    }

    if (entityKind === 'trade') {
      const tp = cfg.trade || {};
      const volume = Math.max(0, numOr(tp.volume, 100));
      for (let i = 0; i < n; i++) {
        out[i] = {
          time: times[i],
          price: samples[i],
          volume,
        };
      }
      return out;
    }

    // scalar
    for (let i = 0; i < n; i++) {
      out[i] = {
        time: times[i],
        value: samples[i],
      };
    }
    return out;
  }

  /* -------------------------------------------------------------------------
   * Default Configuration & Dataset Generation
   * ----------------------------------------------------------------------- */

  function defaultConfig() {
    return {
      entityKind: 'bar',
      generatorKind: 'chirp',
      sampleCount: 256,
      waveform: {
        waveformSamples: 128,
        offsetSamples: 0,
        repetitionsCount: 0,
        noiseAmplitudeFraction: 0,
        noiseSeed: 12345678,
      },
      time: {
        startDate: '2025-01-02',
        timeGranularity: 'day1',
        businessDayCalendar: 'weekendsOnly',
        sessionStartTime: '09:00:00',
        sessionEndTime: '18:00:00',
      },
      ohlcv: {
        mode: 'midFraction',
        candlestickShadowFraction: 0.03,
        candlestickBodyFraction: 0.01,
        volume: 100,
      },
      quote: {
        spreadFraction: 0.02,
        askSize: 100,
        bidSize: 100,
      },
      trade: {
        volume: 100,
      },
      chirp: {
        amplitude: 100,
        minimalValue: 10,
        initialPeriod: 128,
        finalPeriod: 16,
        phaseInPi: 0,
        chirpSweepSamples: 128,
        chirpSweep: 'linearPeriod',
        isBiDirectional: true,
        warmUpPeriods: 0,
      },
      fbm: {
        amplitude: 100,
        minimalValue: 10,
        hurstExponent: 0.63,
        algorithm: 'hosking',
        seed: 123456789,
        normalize: true,
      },
      gbm: {
        amplitude: 100,
        minimalValue: 10,
        drift: 0.05,
        volatility: 0.2,
        seed: 123456789,
        normalize: true,
      },
      step: {
        value1: 10,
        length1: 64,
        value2: 100,
        length2: 192,
      },
      square: {
        amplitude: 100,
        minimalValue: 10,
        period: 64,
        dutyCycle: 0.5,
      },
      sawtooth: {
        amplitude: 100,
        minimalValue: 10,
        sawtoothShape: 'linear',
        isBiDirectional: false,
      },
      sinusoid: {
        amplitude: 100,
        minimalValue: 10,
        period: 32,
        phaseInPi: 0,
      },
      multiSinusoid: {
        minimalValue: 10,
        components: [
          { amplitude: 60, period: 64, phaseInPi: 0 },
          { amplitude: 30, period: 16, phaseInPi: 0 },
        ],
      },
      csv: {
        delimiter: ';',
        timeFormat: 'auto',
        decimals: 'all',
        includeComments: true,
        includeHeader: false,
        includeVolume: true,
        includeBom: false,
        filename: '',
      },
    };
  }

  function generatorDisplayLabel(kind) {
    switch (kind) {
      case 'chirp': return 'Chirp';
      case 'fbm': return 'Fractional Brownian motion';
      case 'gbm': return 'Geometric Brownian motion';
      case 'step': return 'Step';
      case 'square': return 'Square';
      case 'sawtooth': return 'Sawtooth';
      case 'sinusoid': return 'Single sinusoid';
      case 'multiSinusoid': return 'Multiple sinusoids';
      default: return kind;
    }
  }

  function generatorSlug(kind) {
    switch (kind) {
      case 'multiSinusoid': return 'multi-sinusoid';
      default: return kind;
    }
  }

  function defaultFilename(entityKind, generatorKind, sampleCount) {
    return `${generatorSlug(generatorKind)}-${entityKind}-${sampleCount}.csv`;
  }

  function generateDataset(userCfg) {
    const def = defaultConfig();
    const cfg = {
      ...def,
      ...(userCfg || {}),
      waveform: { ...def.waveform, ...((userCfg && userCfg.waveform) || {}) },
      time: { ...def.time, ...((userCfg && userCfg.time) || {}) },
      ohlcv: { ...def.ohlcv, ...((userCfg && userCfg.ohlcv) || {}) },
      quote: { ...def.quote, ...((userCfg && userCfg.quote) || {}) },
      trade: { ...def.trade, ...((userCfg && userCfg.trade) || {}) },
      chirp: { ...def.chirp, ...((userCfg && userCfg.chirp) || {}) },
      fbm: { ...def.fbm, ...((userCfg && userCfg.fbm) || {}) },
      gbm: { ...def.gbm, ...((userCfg && userCfg.gbm) || {}) },
      step: { ...def.step, ...((userCfg && userCfg.step) || {}) },
      square: { ...def.square, ...((userCfg && userCfg.square) || {}) },
      sawtooth: { ...def.sawtooth, ...((userCfg && userCfg.sawtooth) || {}) },
      sinusoid: { ...def.sinusoid, ...((userCfg && userCfg.sinusoid) || {}) },
      multiSinusoid: { ...def.multiSinusoid, ...((userCfg && userCfg.multiSinusoid) || {}) },
      csv: { ...def.csv, ...((userCfg && userCfg.csv) || {}) },
    };

    const entityKind = ENTITY_KINDS.includes(cfg.entityKind) ? cfg.entityKind : 'bar';
    const generatorKind = GENERATOR_KINDS.includes(cfg.generatorKind) ? cfg.generatorKind : 'chirp';
    cfg.entityKind = entityKind;
    cfg.generatorKind = generatorKind;

    const { mids, moniker } = generateMidSeries(cfg);
    const samples = applyNoise(mids, cfg.waveform);
    const times = generateTimestamps(samples.length, cfg.time);
    const data = buildEntities(entityKind, times, samples, cfg);
    const name = `${generatorDisplayLabel(generatorKind)} (${entityKind}, ${samples.length} samples, ${cfg.time.timeGranularity})`;
    const filename = defaultFilename(entityKind, generatorKind, samples.length);

    return {
      entityKind,
      generatorKind,
      data,
      mids,
      samples,
      moniker,
      name,
      filename,
      isIntraday: isIntradayGranularity(cfg.time.timeGranularity),
      config: cfg,
    };
  }

  /* -------------------------------------------------------------------------
   * istudy-Compatible CSV Serialization
   * ----------------------------------------------------------------------- */

  function pad2(n) {
    return n < 10 ? '0' + n : String(n);
  }

  function formatTimestampUtc(date, mode, isIntraday) {
    const y = date.getUTCFullYear();
    const mo = pad2(date.getUTCMonth() + 1);
    const da = pad2(date.getUTCDate());
    const hh = pad2(date.getUTCHours());
    const mm = pad2(date.getUTCMinutes());
    const ss = pad2(date.getUTCSeconds());

    const resolved = mode === 'auto' || !mode ? (isIntraday ? 'datetime' : 'date') : mode;
    switch (resolved) {
      case 'date':
        return `${y}-${mo}-${da}`;
      case 'datetime':
        return `${y}-${mo}-${da} ${hh}:${mm}:${ss}`;
      case 'ticks':
        return `${y}/${mo}/${da} ${hh}:${mm}:${ss}.0000000`;
      case 'iso':
        return `${y}-${mo}-${da}T${hh}:${mm}:${ss}Z`;
      default:
        return isIntraday ? `${y}-${mo}-${da} ${hh}:${mm}:${ss}` : `${y}-${mo}-${da}`;
    }
  }

  function formatCsvNumber(value, decimals) {
    if (!Number.isFinite(value)) return '0';
    if (Object.is(value, -0) || Math.abs(value) < 1e-15) return '0';
    if (decimals === 'all' || decimals === undefined || decimals === null) {
      return String(value);
    }
    const digits = Math.max(0, Math.min(15, Math.floor(Number(decimals))));
    const fixed = value.toFixed(digits);
    if (digits === 0) {
      return fixed === '-0' ? '0' : fixed;
    }
    const trimmed = fixed.replace(/(\.\d*?[1-9])0+$/, '$1').replace(/\.0+$/, '');
    return trimmed === '-0' ? '0' : trimmed;
  }

  /**
   * Column order strictly matching `istudy` CSV specification:
   * - bar:    time;open;high;low;close[;volume]
   * - quote:  time;askPrice;bidPrice[;askSize;bidSize]
   * - trade:  time;price[;volume]
   * - scalar: time;value
   */
  function getCsvColumns(entityKind, includeVolume = true) {
    switch (entityKind) {
      case 'bar':
        return includeVolume
          ? ['time', 'open', 'high', 'low', 'close', 'volume']
          : ['time', 'open', 'high', 'low', 'close'];
      case 'quote':
        return includeVolume
          ? ['time', 'askPrice', 'bidPrice', 'askSize', 'bidSize']
          : ['time', 'askPrice', 'bidPrice'];
      case 'trade':
        return includeVolume
          ? ['time', 'price', 'volume']
          : ['time', 'price'];
      case 'scalar':
      default:
        return ['time', 'value'];
    }
  }

  function formatCsv(dataset, csvOverrides) {
    const opts = {
      ...defaultConfig().csv,
      ...((dataset && dataset.config && dataset.config.csv) || {}),
      ...(csvOverrides || {}),
    };
    const delimiter = opts.delimiter === ',' || opts.delimiter === '\t' || opts.delimiter === ';'
      ? opts.delimiter
      : ';';
    const includeVolume = opts.includeVolume !== false;
    const columns = getCsvColumns(dataset.entityKind, includeVolume);
    const lines = [];

    if (opts.includeComments !== false) {
      if (dataset.name) lines.push(`# ${dataset.name}`);
      if (dataset.moniker) lines.push(`# ${dataset.moniker}`);
      if (!opts.includeHeader) {
        lines.push(`# ${columns.join(delimiter)}`);
      }
    }
    if (opts.includeHeader) {
      lines.push(columns.join(delimiter));
    }

    const rows = dataset.data || [];
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      const cells = new Array(columns.length);
      cells[0] = formatTimestampUtc(row.time, opts.timeFormat, dataset.isIntraday);
      for (let c = 1; c < columns.length; c++) {
        cells[c] = formatCsvNumber(row[columns[c]], opts.decimals);
      }
      lines.push(cells.join(delimiter));
    }

    const body = lines.join('\n') + '\n';
    return opts.includeBom ? '\ufeff' + body : body;
  }

  return {
    ENTITY_KINDS,
    GENERATOR_KINDS,
    CHIRP_SWEEPS,
    FBM_ALGORITHMS,
    SAWTOOTH_SHAPES,
    OHLCV_MODES,
    TIME_GRANULARITIES,
    BUSINESS_DAY_CALENDARS,
    ChirpGenerator,
    createUniformRng,
    createNormalRng,
    generateFgnHosking,
    generateFgnCirculant,
    generateFbmPath,
    generateGbmPath,
    isBusinessDayUtc,
    isIntradayGranularity,
    generateTimestamps,
    defaultConfig,
    defaultFilename,
    generatorDisplayLabel,
    generateDataset,
    getCsvColumns,
    formatTimestampUtc,
    formatCsvNumber,
    formatCsv,
  };
});
