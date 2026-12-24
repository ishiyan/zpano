/// Identifies an indicator by enumerating all implemented indicators.
/// Values are 0-based (unlike Go's iota+1).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[repr(u8)]
pub enum Identifier {
    // ── common ────────────────────────────────────────────────────────────
    /// Identifies the Absolute Price Oscillator (APO) indicator.
    AbsolutePriceOscillator = 0,
    /// Identifies the Exponential Moving Average (EMA) indicator.
    ExponentialMovingAverage = 1,
    /// Identifies the Linear Regression (LINEARREG) indicator.
    LinearRegression = 2,
    /// Identifies the Momentum (MOM) indicator.
    Momentum = 3,
    /// Identifies the Pearson's Correlation Coefficient (CORREL) indicator.
    PearsonsCorrelationCoefficient = 4,
    /// Identifies the Rate of Change (ROC) indicator.
    RateOfChange = 5,
    /// Identifies the Rate of Change Percent (ROCP) indicator.
    RateOfChangePercent = 6,
    /// Identifies the Rate of Change Ratio (ROCR / ROCR100) indicator.
    RateOfChangeRatio = 7,
    /// Identifies the Simple Moving Average (SMA) indicator.
    SimpleMovingAverage = 8,
    /// Identifies the Standard Deviation (STDEV) indicator.
    StandardDeviation = 9,
    /// Identifies the Triangular Moving Average (TRIMA) indicator.
    TriangularMovingAverage = 10,
    /// Identifies the Variance (VAR) indicator.
    Variance = 11,
    /// Identifies the Weighted Moving Average (WMA) indicator.
    WeightedMovingAverage = 12,

    // ── arnaud legoux ──────────────────────────────────────────────────────
    /// Identifies the Arnaud Legoux Moving Average (ALMA) indicator.
    ArnaudLegouxMovingAverage = 13,

    // ── donald lambert ─────────────────────────────────────────────────────
    /// Identifies the Donald Lambert Commodity Channel Index (CCI) indicator.
    CommodityChannelIndex = 14,

    // ── gene quong ─────────────────────────────────────────────────────────
    /// Identifies the Gene Quong Money Flow Index (MFI) indicator.
    MoneyFlowIndex = 15,

    // ── george lane ────────────────────────────────────────────────────────
    /// Identifies the George Lane Stochastic Oscillator (STOCH) indicator.
    Stochastic = 16,

    // ── gerald appel ───────────────────────────────────────────────────────
    /// Identifies Gerald Appel's Moving Average Convergence Divergence (MACD) indicator.
    MovingAverageConvergenceDivergence = 17,
    /// Identifies the Gerald Appel Percentage Price Oscillator (PPO) indicator.
    PercentagePriceOscillator = 18,

    // ── igor livshin ───────────────────────────────────────────────────────
    /// Identifies the Igor Livshin Balance of Power (BOP) indicator.
    BalanceOfPower = 19,

    // ── jack hutson ────────────────────────────────────────────────────────
    /// Identifies Jack Hutson's Triple Exponential Moving Average Oscillator (TRIX) indicator.
    TripleExponentialMovingAverageOscillator = 20,

    // ── john bollinger ─────────────────────────────────────────────────────
    /// Identifies the Bollinger Bands (BB) indicator.
    BollingerBands = 21,
    /// Identifies John Bollinger's Bollinger Bands Trend (BBTrend) indicator.
    BollingerBandsTrend = 22,

    // ── john ehlers ────────────────────────────────────────────────────────
    /// Identifies the Ehlers Autocorrelation Indicator (ACI) heatmap, a bank of Pearson
    /// correlation coefficients between the current filtered series and a lagged copy
    /// of itself, following EasyLanguage listing 8-2.
    AutoCorrelationIndicator = 23,
    /// Identifies the Ehlers Autocorrelation Periodogram (ACP) heatmap, a discrete Fourier
    /// transform of the autocorrelation function over a configurable cycle-period range,
    /// following EasyLanguage listing 8-3.
    AutoCorrelationPeriodogram = 24,
    /// Identifies the Ehlers Center of Gravity Oscillator (COG) indicator.
    CenterOfGravityOscillator = 25,
    /// Identifies the Ehlers Comb Band-Pass Spectrum (CBPS) heatmap indicator, a bank of
    /// 2-pole band-pass filters (one per cycle period) fed by a Butterworth highpass +
    /// Super Smoother pre-filter cascade, following EasyLanguage listing 10-1.
    CombBandPassSpectrum = 26,
    /// Identifies the Ehlers Corona Signal To Noise Ratio (CSNR) heatmap indicator, exposing
    /// the intensity raster heatmap column and the current SNR mapped into the parameter range.
    CoronaSignalToNoiseRatio = 27,
    /// Identifies the Ehlers Corona Spectrum (CSPECT) heatmap indicator, exposing the dB
    /// heatmap column, the weighted dominant cycle estimate and its 5-sample median.
    CoronaSpectrum = 28,
    /// Identifies the Ehlers Corona Swing Position (CSWING) heatmap indicator, exposing the
    /// intensity raster heatmap column and the current swing position mapped into the parameter range.
    CoronaSwingPosition = 29,
    /// Identifies the Ehlers Corona Trend Vigor (CTV) heatmap indicator, exposing the intensity
    /// raster heatmap column and the current trend vigor scaled into the parameter range.
    CoronaTrendVigor = 30,
    /// Identifies the Ehlers Cyber Cycle (CC) indicator.
    CyberCycle = 31,
    /// Identifies the Ehlers Discrete Fourier Transform Spectrum (DFTPS) heatmap indicator,
    /// a mean-subtracted DFT power spectrum over a configurable cycle-period range.
    DiscreteFourierTransformSpectrum = 32,
    /// Identifies the Ehlers Dominant Cycle (DC) indicator, exposing raw period, smoothed period and phase.
    DominantCycle = 33,
    /// Identifies the Ehlers Fractal Adaptive Moving Average (FRAMA) indicator.
    FractalAdaptiveMovingAverage = 34,
    /// Identifies the Ehlers Hilbert Transformer Instantaneous Trend Line (HTITL) indicator,
    /// exposing trend value and dominant cycle period.
    HilbertTransformerInstantaneousTrendLine = 35,
    /// Identifies the Ehlers Instantaneous Trend Line (iTrend) indicator.
    InstantaneousTrendLine = 36,
    /// Identifies the Ehlers MESA Adaptive Moving Average (MAMA) indicator.
    MesaAdaptiveMovingAverage = 37,
    /// Identifies the Ehlers Roofing Filter indicator.
    RoofingFilter = 38,
    /// Identifies the Ehlers Sine Wave (SW) indicator, exposing sine value, lead sine,
    /// band, dominant cycle period and phase.
    SineWave = 39,
    /// Identifies the Ehlers Super Smoother (SS) indicator.
    SuperSmoother = 40,
    /// Identifies the Ehlers Trend / Cycle Mode (TCM) indicator, exposing the trend/cycle
    /// value (+1 in trend, -1 in cycle), trend/cycle mode flags, instantaneous trend line,
    /// sine wave, lead sine wave, dominant cycle period and phase.
    TrendCycleMode = 41,
    /// Identifies the Ehlers Zero-lag Error-Correcting Exponential Moving Average (ZECEMA) indicator.
    ZeroLagErrorCorrectingExponentialMovingAverage = 42,
    /// Identifies the Ehlers Zero-lag Exponential Moving Average (ZEMA) indicator.
    ZeroLagExponentialMovingAverage = 43,
    /// Identifies the Ehlers Transformed Discrete Fourier Transform Spectrum (TDFTS) heatmap indicator,
    /// a nonlinearly sharpened DFT decibel spectrum with 3 dB dominant cycle over a configurable range.
    TransformedDiscreteFourierTransformSpectrum = 138,
    /// Identifies Ehlers' Autocorrelation Heatmap (ACH) indicator, a signed Pearson
    /// lag-correlation map of Ultimate-Smoother prices across `[0, max_lag]`.
    AutoCorrelationHeatmap = 139,
    /// Identifies Ehlers' Roofed Autocorrelation Heatmap (RACH) indicator, a `[0, 1]` mapped
    /// Pearson lag-correlation map of Roofing-Filter prices across `[min_lag, max_lag]`.
    RoofedAutoCorrelationHeatmap = 140,
    /// Identifies Ehlers' Filter Bank Spectrum (FBS) indicator, a channelized bandpass
    /// dB spectrum across `[min_period, max_period]` with dominant cycle and tuned sine/cosine.
    FilterBankSpectrum = 141,
    /// Identifies Ehlers' Griffiths Spectrum (GS) indicator, an all-pole LMS adaptive
    /// power spectrum across `[lower_bound, upper_bound]` with instantaneous peak period.
    GriffithsSpectrum = 142,
    /// Identifies Ehlers' Griffiths Dominant Cycle (GDC) indicator, the slew-limited
    /// peak period of the unsmoothed adaptive LMS all-pole spectrum.
    GriffithsDominantCycle = 143,
    /// Identifies Ehlers' Griffiths Predictor (GP) indicator, a band-limited
    /// AGC-normalized adaptive LMS signal with multi-step linear prediction.
    GriffithsPredictor = 144,
    /// Identifies Ehlers' Band-Pass Indicator (BPI), a fixed-period band-pass
    /// resonator with AGC peak normalization and high-passed leading trigger.
    BandPassIndicator = 145,
    /// Identifies Ehlers' Decycler (DCCL) indicator, a single-pole low-pass
    /// trend filter formed by high-pass cancellation.
    Decycler = 146,
    /// Identifies Ehlers' Decycler Oscillator (DCCLOSC) indicator, an oscillator
    /// subtracting two two-pole high-pass filters.
    DecyclerOscillator = 147,
    /// Identifies Ehlers' Hurst Coefficient (HURST) indicator, estimating
    /// market structure via half-window box-counting fractal dimension and SuperSmoother.
    HurstCoefficient = 148,
    /// Identifies Ehlers' Empirical Mode Decomposition (EMD) indicator, separating
    /// cycle and trend modes via two-pole bandpass filtering and held-extremum envelopes.
    EmpiricalModeDecomposition = 149,
    /// Identifies Ehlers' Deviation-Scaled Moving Average (DSMA) indicator, an
    /// RMS-normalized SuperSmoother adaptive moving average.
    DeviationScaledMovingAverage = 150,
    /// Identifies Ehlers' Deviation-Scaled Oscillator (DSOSC) indicator, an
    /// RMS-normalized SuperSmoother oscillator.
    DeviationScaledOscillator = 151,
    /// Identifies Ehlers' Ultimate Smoother (ULSM) indicator, a second-order
    /// low-pass filter formed by subtracting a two-pole high-pass response.
    UltimateSmoother = 152,
    /// Identifies Ehlers' Ultimate Oscillator (ULOSC) indicator, an RMS-normalized
    /// difference of two parallel second-order high-pass filters.
    UltimateOscillatorEhlers = 153,
    /// Identifies Ehlers' Ultimate Bands (ULB) indicator, pairing an Ultimate Smoother
    /// center line with a zero-origin residual RMS envelope.
    UltimateBands = 154,
    /// Identifies Ehlers' Ultimate Channel (ULCH) indicator, pairing an Ultimate Smoother
    /// center line with an Ultimate Smoother smoothed-true-range envelope.
    UltimateChannel = 155,
    /// Identifies Ehlers' Ultimate Strength Index (ULSI) indicator, a low-lag
    /// normalized balance of Ultimate Smoother-filtered upward and downward strengths.
    UltimateStrengthIndex = 156,
    /// Identifies Ehlers' Universal Oscillator (UNOSC) indicator, combining two-bar
    /// whitening, SuperSmoother filtering, and peak-envelope AGC normalization.
    UniversalOscillator = 157,
    /// Identifies Ehlers' Synthetic Oscillator (SYOSC) indicator, synthesizing a
    /// bounded sine-wave oscillator from measured dominant cycle and bandpass resets.
    SyntheticOscillator = 158,
    /// Identifies Ehlers' Elegant Oscillator (ELOSC) indicator, combining two-bar
    /// whitening, 50-bar RMS normalization, inverse Fisher soft-limiting, and SuperSmoother filtering.
    ElegantOscillator = 159,
    /// Identifies Ehlers' Cybernetic Oscillator (CYOSC) indicator, cascading a
    /// second-order high-pass filter and SuperSmoother normalized by a 100-bar RMS.
    CyberneticOscillator = 160,
    /// Identifies Ehlers' Reflex (REFL) indicator, a chord-detrended SuperSmoother
    /// oscillator normalized by an exponential root mean square.
    Reflex = 161,
    /// Identifies Ehlers' Trendflex (TRFL) indicator, a trend-retaining SuperSmoother
    /// oscillator normalized by an exponential root mean square.
    Trendflex = 162,
    /// Identifies Ehlers' Projected Moving Average (PMA) indicator.
    ProjectedMovingAverage = 163,
    /// Identifies Ehlers' Laguerre Filter (LGFIL) indicator.
    LaguerreFilter = 164,
    /// Identifies Ehlers' Laguerre Oscillator (LGOSC) indicator.
    LaguerreOscillator = 165,
    /// Identifies Ehlers' Moving Average Difference (MAD) indicator.
    MovingAverageDifference = 166,
    /// Identifies Ehlers' Moving Average Difference-Hann (MADH) indicator.
    MovingAverageDifferenceHann = 167,
    /// Identifies Ehlers' Autocorrelation Reversals (ACR) indicator.
    AutoCorrelationReversals = 168,
    /// Identifies Ehlers' Correlation Angle (CORA) indicator.
    CorrelationAngle = 169,
    /// Identifies Ehlers' Correlation Trend (CORT) indicator.
    CorrelationTrend = 170,
    /// Identifies Ehlers' Voss Predictive Filter (VOSS) indicator.
    VossPredictiveFilter = 171,
    /// Identifies Ehlers' Recursive Median Filter (RMF) indicator.
    RecursiveMedianFilter = 172,
    /// Identifies Ehlers' Median-Average Adaptive Filter (MAAF) indicator.
    MedianAverageAdaptiveFilter = 173,
    /// Identifies Ehlers' AutoTune Filter (AUTF) indicator.
    AutoTuneFilter = 174,
    /// Identifies Ehlers' One Euro Filter (OEF) indicator.
    OneEuroFilter = 175,
    /// Identifies Ehlers' Super Passband Filter (SPBF) indicator.
    SuperPassbandFilter = 176,
    /// Identifies Ehlers' Truncated Bandpass Filter (TBPF) indicator.
    TruncatedBandpassFilter = 177,
    /// Identifies Ehlers' Jack and Jill (JNJ) indicator.
    JackAndJill = 178,
    /// Identifies Ehlers' Quotient Transform (QUOTR) indicator.
    QuotientTransform = 179,
    /// Ehlers' Fourier Series Analysis (FSA).
    FourierSeriesAnalysis = 180,
    /// Ehlers' AM Detector (AMD).
    AmDetector = 181,
    /// Ehlers' FM Demodulator (FMD).
    FmDemodulator = 182,
    /// Ehlers' Reversion Index (REVI).
    ReversionIndex = 183,
    /// Ehlers' Relative Vigor Index (RVI).
    RelativeVigorIndex = 184,
    /// Ehlers' Continuation Index (CONI).
    ContinuationIndex = 185,
    /// Ehlers' Even Better Sinewave (EBS).
    EvenBetterSinewave = 186,

    /// Identifies Ehlers' Hilbert Transformer Indicator (HTI).
    HilbertTransformerIndicator = 187,

    /// Identifies Ehlers' MESA Stochastic (MESTO) indicator.
    MesaStochastic = 188,
    SwissArmyKnife = 189,
    /// Ehlers' Fisher Adaptive Relative Strength Index (FARSI).
    FisherAdaptiveRelativeStrengthIndex = 190,
    /// Identifies Ehlers' Fisher Deviation-Scaled Oscillator (FDSO).
    FisherDeviationScaledOscillator = 191,
    /// Identifies Ehlers' Inverse Fisher Adaptive Stochastic (IFAST).
    InverseFisherAdaptiveStochastic = 192,

    /// Identifies Ehlers' Inverse Fisher Cyber Cycle (IFCC).
    InverseFisherCyberCycle = 193,

    /// Identifies Ehlers' Directional Movement Hann (DMH).
    DirectionalMovementHann = 194,
    RsiHann = 195,
    /// Ehlers' RSI with Noise Elimination Technology (RSIN).
    RsiNet = 196,
    /// Identifies Ehlers' Rocket RSI (RORSI).
    RocketRsi = 197,
    /// Identifies Ehlers' My RSI (MYRSI).
    MyRsi = 198,
    /// Identifies Ehlers' Modified Relative Strength Index (MODRSI).
    ModifiedRelativeStrengthIndex = 199,
    /// Identifies Ehlers' Adaptive Relative Strength Index (ADARSI).
    AdaptiveRelativeStrengthIndex = 200,

    /// Ehlers' Adaptive SuperSmoother (ADASUS).
    AdaptiveSuperSmoother = 201,

    /// Ehlers' Adaptive Stochastic (ADASTO).
    AdaptiveStochastic = 202,

    /// Ehlers’ Adaptive Band-Pass Indicator (ADABPI).
    AdaptiveBandPassIndicator = 203,

    /// Ehlers' Adaptive Commodity Channel Index (ADACCI).
    AdaptiveCommodityChannelIndex = 204,

    /// Ehlers' Swami Commodity Channel Index (SWACCI).
    SwamiCommodityChannelIndex = 205,

    /// Ehlers' Swami Relative Strength Index (SWARSI).
    SwamiRelativeStrengthIndex = 206,

    /// Ehlers' Swami Stochastic (SWASTO).
    SwamiStochastic = 207,

    /// Ehlers' Swami Aroon (SWAARO).
    SwamiAroon = 208,

    /// Ehlers' Swami Convolution (SWACON).
    SwamiConvolution = 209,

    /// Identifies Ehlers' Swami Market Mode (SWAMAM).
    SwamiMarketMode = 210,

    /// Ehlers' Swami Swing Wave (SWASW).
    SwamiSwingWave = 211,
    /// Identifies Ehlers' Reverse EMA (REEMA).
    ReverseEma = 212,

    // ── joseph granville ───────────────────────────────────────────────────
    /// Identifies the Joseph Granville On-Balance Volume (OBV) indicator.
    OnBalanceVolume = 44,

    // ── larry williams ─────────────────────────────────────────────────────
    /// Identifies the Larry Williams Ultimate Oscillator (ULTOSC) indicator.
    UltimateOscillator = 45,
    /// Identifies the Larry Williams Williams %R (WILL%R) indicator.
    WilliamsPercentR = 46,

    // ── Lars von Thienen research ──
    /// bartels-periodicity-score research indicator.
    BartelsPeriodicityScore = 120,
    /// complete-cycle-scanner research indicator.
    CompleteCycleScanner = 121,
    /// composite-cycle research indicator.
    CompositeCycle = 122,
    /// cycle-phase-score research indicator.
    CyclePhaseScore = 123,
    /// cycle-polarity research indicator.
    CyclePolarity = 124,
    /// cycle-strength research indicator.
    CycleStrength = 125,
    /// cycle-swing-momentum research indicator.
    CycleSwingMomentum = 126,
    /// cyclic-smoothed-relative-strength-index research indicator.
    CyclicSmoothedRelativeStrengthIndex = 127,
    /// detrended-rhythm-oscillators research indicator.
    DetrendedRhythmOscillators = 128,
    /// dominant-market-vibration research indicator.
    DominantMarketVibration = 129,
    /// dynamic-cycle-explorer research indicator.
    DynamicCycleExplorer = 130,
    /// goertzel-cycle-spectrum research indicator.
    GoertzelCycleSpectrum = 131,
    /// hodrick-prescott-smoothing-and-detrending research indicator.
    HodrickPrescottSmoothingAndDetrending = 132,
    /// metonic-relative-strength-index research indicator.
    MetonicRelativeStrengthIndex = 133,
    /// metonic-sentiment-index research indicator.
    MetonicSentimentIndex = 134,
    /// metonic-williams-percent-r research indicator.
    MetonicWilliamsPercentR = 135,
    /// phasing-oscillator research indicator.
    PhasingOscillator = 136,
    /// zero-lag-exponential-moving-average research indicator.
    LarsVonThienenZeroLagExponentialMovingAverage = 137,


    // ── manfred durschner ──────────────────────────────────────────────────
    /// Identifies the New Moving Average (NMA) indicator by Durschner.
    NewMovingAverage = 47,

    // ── marc chaikin ───────────────────────────────────────────────────────
    /// Identifies the Marc Chaikin Advance-Decline (A/D) indicator.
    AdvanceDecline = 48,
    /// Identifies the Marc Chaikin Advance-Decline Oscillator (ADOSC) indicator.
    AdvanceDeclineOscillator = 49,

    // ── mark jurik ─────────────────────────────────────────────────────────
    /// Identifies the Jurik Adaptive Relative Trend Strength Index (JARSX) indicator.
    JurikAdaptiveRelativeTrendStrengthIndex = 50,
    /// Identifies the Jurik Adaptive Zero Lag Velocity (JAVEL) indicator.
    JurikAdaptiveZeroLagVelocity = 51,
    /// Identifies the Jurik Commodity Channel Index (JCCX) indicator.
    JurikCommodityChannelIndex = 52,
    /// Identifies the Jurik Composite Fractal Behavior Index (CFB) indicator.
    JurikCompositeFractalBehaviorIndex = 53,
    /// Identifies the Jurik Directional Movement Index (DMX) indicator.
    JurikDirectionalMovementIndex = 54,
    /// Identifies the Jurik Fractal Adaptive Zero Lag Velocity (JVELCFB) indicator.
    JurikFractalAdaptiveZeroLagVelocity = 55,
    /// Identifies the Jurik Moving Average (JMA) indicator.
    JurikMovingAverage = 56,
    /// Identifies the Jurik Relative Trend Strength Index (RSX) indicator.
    JurikRelativeTrendStrengthIndex = 57,
    /// Identifies the Jurik Turning Point Oscillator (JTPO) indicator.
    JurikTurningPointOscillator = 58,
    /// Identifies the Jurik Wavelet Sampler (WAV) indicator.
    JurikWaveletSampler = 59,
    /// Identifies the Jurik Zero Lag Velocity (VEL) indicator.
    JurikZeroLagVelocity = 60,

    // ── patrick mulloy ─────────────────────────────────────────────────────
    /// Identifies the Double Exponential Moving Average (DEMA) indicator.
    DoubleExponentialMovingAverage = 61,
    /// Identifies the Triple Exponential Moving Average (TEMA) indicator.
    TripleExponentialMovingAverage = 62,

    // ── perry kaufman ──────────────────────────────────────────────────────
    /// Identifies the Kaufman Adaptive Moving Average (KAMA) indicator.
    KaufmanAdaptiveMovingAverage = 63,

    // ── tim tillson ────────────────────────────────────────────────────────
    /// Identifies the T2 Exponential Moving Average (T2EMA) indicator.
    T2ExponentialMovingAverage = 64,
    /// Identifies the T3 Exponential Moving Average (T3EMA) indicator.
    T3ExponentialMovingAverage = 65,

    // ── tushar chande ──────────────────────────────────────────────────────
    /// Identifies the Tushar Chande Aroon (AROON) indicator.
    Aroon = 66,
    /// Identifies the Chande Momentum Oscillator (CMO) indicator.
    ChandeMomentumOscillator = 67,
    /// Identifies the Tushar Chande Stochastic RSI (STOCHRSI) indicator.
    StochasticRelativeStrengthIndex = 68,

    // ── vladimir kravchuk ──────────────────────────────────────────────────
    /// Identifies Vladimir Kravchuk's Adaptive Trend and Cycle Filter (ATCF) suite: a bank
    /// of five FIR filters (FATL, SATL, RFTL, RSTL, RBCI) plus three composites (FTLM, STLM, PCCI).
    AdaptiveTrendAndCycleFilter = 69,

    // ── welles wilder ──────────────────────────────────────────────────────
    /// Identifies the Welles Wilder Average Directional Movement Index (ADX) indicator.
    AverageDirectionalMovementIndex = 70,
    /// Identifies the Welles Wilder Average Directional Movement Index Rating (ADXR) indicator.
    AverageDirectionalMovementIndexRating = 71,
    /// Identifies the Welles Wilder Average True Range (ATR) indicator.
    AverageTrueRange = 72,
    /// Identifies the Welles Wilder Directional Indicator Minus (-DI) indicator.
    DirectionalIndicatorMinus = 73,
    /// Identifies the Welles Wilder Directional Indicator Plus (+DI) indicator.
    DirectionalIndicatorPlus = 74,
    /// Identifies the Welles Wilder Directional Movement Index (DX) indicator.
    DirectionalMovementIndex = 75,
    /// Identifies the Welles Wilder Directional Movement Minus (-DM) indicator.
    DirectionalMovementMinus = 76,
    /// Identifies the Welles Wilder Directional Movement Plus (+DM) indicator.
    DirectionalMovementPlus = 77,
    /// Identifies the Welles Wilder Normalized Average True Range (NATR) indicator.
    NormalizedAverageTrueRange = 78,
    /// Identifies the Welles Wilder Parabolic Stop And Reverse (SAR) indicator.
    ParabolicStopAndReverse = 79,
    /// Identifies the Relative Strength Index (RSI) indicator.
    RelativeStrengthIndex = 80,
    /// Identifies the Welles Wilder True Range (TR) indicator.
    TrueRange = 81,

    // ── custom ────────────────────────────────────────────────────────────
    /// Identifies the Goertzel power spectrum (GOERTZEL) indicator.
    GoertzelSpectrum = 82,
    /// Identifies the Maximum Entropy Spectrum (MESPECT) heatmap indicator, a Burg
    /// maximum-entropy auto-regressive power spectrum over a configurable cycle-period range.
    MaximumEntropySpectrum = 83,

    // ── jean-philippe poton ───────────────────────────────────────────────
    /// Identifies the Fractal Dimension Index (FDI) indicator.
    FractalDimensionIndex = 84,
    /// Identifies the Fractal Graph Dimension Index (FGDI) indicator.
    FractalGraphDimensionIndex = 85,
    /// Identifies the Fractal Adaptive Simple Moving Average (FRASMA) indicator.
    FractalAdaptiveSimpleMovingAverage = 86,
    /// Identifies the Fractal Adaptive Simple Moving Average 2 (FRASMA2) indicator.
    FractalAdaptiveSimpleMovingAverage2 = 87,
    /// Identifies the RS Fractal Adaptive Simple Moving Average (RSFRASMA) indicator.
    RescaledFractalAdaptiveSimpleMovingAverage = 88,
    /// Identifies the Fractal Bands (FBAN) indicator.
    FractalBands = 89,
    /// Identifies the Fractal Bands Hybride Adaptive (FBANHA) indicator.
    FractalBandsHybrideAdaptive = 90,
    /// Identifies the Fractional Bands (FCTBAN) indicator.
    FractionalBands = 91,
    /// Identifies the Hurst Difference (HURDIF) indicator.
    HurstDifference = 92,

    // ── doug schaff ───────────────────────────────────────────────────────
    /// Identifies the Doug Schaff Schaff Trend Cycle (STC) indicator.
    SchaffTrendCycle = 93,

    // ── don mak ───────────────────────────────────────────────────────────
    /// Identifies the Don Mak Adaptive Exponential Moving Average (AEMA) indicator.
    AdaptiveExponentialMovingAverage = 94,
    /// Identifies the Don Mak Instantaneous Sine Wave Period (ISWP) indicator.
    InstantaneousSineWavePeriod = 95,
    /// Identifies the Don Mak Polynomial Fit Derivative (PFD) indicator.
    PolynomialFitDerivative = 96,
    /// Identifies the Don Mak Mexican Hat Wavelet (MHW) indicator.
    MexicanHatWavelet = 97,
    /// Identifies the Don Mak Sinc Wavelet Band-Pass (SWB) indicator.
    SincWaveletBandpass = 98,
    /// Identifies the Don Mak Modified Exponential Moving Average (MEMA) indicator.
    ModifiedExponentialMovingAverage = 99,
    /// Identifies the Don Mak Velocity-Corrected Exponential Moving Average (VCEMA) indicator.
    VelocityCorrectedExponentialMovingAverage = 100,
    /// Identifies the Don Mak Polynomial Forecast (POF) indicator.
    PolynomialForecast = 101,
    /// Identifies the Don Mak Parabolic Vertex (PVTX) indicator.
    ParabolicVertex = 102,
    /// Identifies the Don Mak Cubic Vertex (CVTX) indicator.
    CubicVertex = 103,
    /// Identifies the Raymond Lee Quantum Price Levels (QPL) indicator.
    QuantumPriceLevels = 104,
    /// Identifies the Zurab Silagadze Moving Mini-Max (MMM) indicator.
    MovingMiniMax = 105,
    /// Identifies the William Blau True Strength Index (TSI) indicator.
    TrueStrengthIndex = 106,
    /// Identifies the William Blau Ergodic Oscillator (ERGODIC) indicator.
    ErgodicOscillator = 107,
    /// Identifies the William Blau Mean Deviation Index (MDI) indicator.
    MeanDeviationIndex = 108,
    /// Identifies the William Blau MACD Index (MACDI) indicator.
    MacdIndex = 109,
    /// Identifies the William Blau Double-Smoothed Momenta (DM) indicator.
    DoubleSmoothedMomenta = 110,
    /// Identifies the William Blau Candlestick Momentum Index (CMI) indicator.
    CandlestickMomentumIndex = 111,
    /// Identifies the William Blau Candlestick Strength Index (CSI) indicator.
    CandlestickStrengthIndex = 112,
    /// Identifies the William Blau Stochastic Momentum Index (SMI) indicator.
    StochasticMomentumIndex = 113,
    /// Identifies the William Blau Double Smoothed Stochastic (DSS) indicator.
    DoubleSmoothedStochastic = 114,
    /// Identifies the William Blau Directional Trend Index (DTI) indicator.
    DirectionalTrendIndex = 115,
    /// Identifies the William Blau Tick Volume Indicator (TVI) indicator.
    TickVolumeIndicator = 116,
    /// Identifies the William Blau Slope Divergence TSI Filter (SDTSI) indicator.
    SlopeDivergenceTsiFilter = 117,
    /// Identifies the William Blau ADX-Type Filter (ATF) indicator.
    AdxTypeFilter = 118,
    /// Identifies the William Blau Nonambiguous Trend Filter (NTF) indicator.
    NonambiguousTrendFilter = 119,

}

impl Identifier {
    /// Returns the camelCase string representation matching Go's String().
    pub fn as_str(&self) -> &'static str {
        match self {
            Self::AbsolutePriceOscillator => "absolutePriceOscillator",
            Self::ExponentialMovingAverage => "exponentialMovingAverage",
            Self::LinearRegression => "linearRegression",
            Self::Momentum => "momentum",
            Self::PearsonsCorrelationCoefficient => "pearsonsCorrelationCoefficient",
            Self::RateOfChange => "rateOfChange",
            Self::RateOfChangePercent => "rateOfChangePercent",
            Self::RateOfChangeRatio => "rateOfChangeRatio",
            Self::SimpleMovingAverage => "simpleMovingAverage",
            Self::StandardDeviation => "standardDeviation",
            Self::TriangularMovingAverage => "triangularMovingAverage",
            Self::Variance => "variance",
            Self::WeightedMovingAverage => "weightedMovingAverage",
            Self::ArnaudLegouxMovingAverage => "arnaudLegouxMovingAverage",
            Self::CommodityChannelIndex => "commodityChannelIndex",
            Self::MoneyFlowIndex => "moneyFlowIndex",
            Self::Stochastic => "stochastic",
            Self::MovingAverageConvergenceDivergence => "movingAverageConvergenceDivergence",
            Self::PercentagePriceOscillator => "percentagePriceOscillator",
            Self::BalanceOfPower => "balanceOfPower",
            Self::TripleExponentialMovingAverageOscillator => {
                "tripleExponentialMovingAverageOscillator"
            }
            Self::BollingerBands => "bollingerBands",
            Self::BollingerBandsTrend => "bollingerBandsTrend",
            Self::AutoCorrelationIndicator => "autoCorrelationIndicator",
            Self::AutoCorrelationPeriodogram => "autoCorrelationPeriodogram",
            Self::CenterOfGravityOscillator => "centerOfGravityOscillator",
            Self::CombBandPassSpectrum => "combBandPassSpectrum",
            Self::CoronaSignalToNoiseRatio => "coronaSignalToNoiseRatio",
            Self::CoronaSpectrum => "coronaSpectrum",
            Self::CoronaSwingPosition => "coronaSwingPosition",
            Self::CoronaTrendVigor => "coronaTrendVigor",
            Self::CyberCycle => "cyberCycle",
            Self::DiscreteFourierTransformSpectrum => "discreteFourierTransformSpectrum",
            Self::DominantCycle => "dominantCycle",
            Self::FractalAdaptiveMovingAverage => "fractalAdaptiveMovingAverage",
            Self::HilbertTransformerInstantaneousTrendLine => {
                "hilbertTransformerInstantaneousTrendLine"
            }
            Self::InstantaneousTrendLine => "instantaneousTrendLine",
            Self::MesaAdaptiveMovingAverage => "mesaAdaptiveMovingAverage",
            Self::RoofingFilter => "roofingFilter",
            Self::SineWave => "sineWave",
            Self::SuperSmoother => "superSmoother",
            Self::TrendCycleMode => "trendCycleMode",
            Self::ZeroLagErrorCorrectingExponentialMovingAverage => {
                "zeroLagErrorCorrectingExponentialMovingAverage"
            }
            Self::ZeroLagExponentialMovingAverage => "zeroLagExponentialMovingAverage",
            Self::TransformedDiscreteFourierTransformSpectrum => {
                "transformedDiscreteFourierTransformSpectrum"
            }
            Self::AutoCorrelationHeatmap => "autoCorrelationHeatmap",
            Self::RoofedAutoCorrelationHeatmap => "roofedAutoCorrelationHeatmap",
            Self::FilterBankSpectrum => "filterBankSpectrum",
            Self::GriffithsSpectrum => "griffithsSpectrum",
            Self::GriffithsDominantCycle => "griffithsDominantCycle",
            Self::GriffithsPredictor => "griffithsPredictor",
            Self::BandPassIndicator => "bandPassIndicator",
            Self::Decycler => "decycler",
            Self::DecyclerOscillator => "decyclerOscillator",
            Self::HurstCoefficient => "hurstCoefficient",
            Self::EmpiricalModeDecomposition => "empiricalModeDecomposition",
            Self::DeviationScaledMovingAverage => "deviationScaledMovingAverage",
            Self::DeviationScaledOscillator => "deviationScaledOscillator",
            Self::UltimateSmoother => "ultimateSmoother",
            Self::UltimateOscillatorEhlers => "ultimateOscillatorEhlers",
            Self::UltimateBands => "ultimateBands",
            Self::UltimateChannel => "ultimateChannel",
            Self::UltimateStrengthIndex => "ultimateStrengthIndex",
            Self::UniversalOscillator => "universalOscillator",
            Self::SyntheticOscillator => "syntheticOscillator",
            Self::ElegantOscillator => "elegantOscillator",
            Self::CyberneticOscillator => "cyberneticOscillator",
            Self::Reflex => "reflex",
            Self::Trendflex => "trendflex",
            Self::ProjectedMovingAverage => "projectedMovingAverage",
            Self::LaguerreFilter => "laguerreFilter",
            Self::LaguerreOscillator => "laguerreOscillator",
            Self::MovingAverageDifference => "movingAverageDifference",
            Self::MovingAverageDifferenceHann => "movingAverageDifferenceHann",
            Self::AutoCorrelationReversals => "autoCorrelationReversals",
            Self::CorrelationAngle => "correlationAngle",
            Self::CorrelationTrend => "correlationTrend",
            Self::VossPredictiveFilter => "vossPredictiveFilter",
            Self::RecursiveMedianFilter => "recursiveMedianFilter",
            Self::MedianAverageAdaptiveFilter => "medianAverageAdaptiveFilter",
            Self::AutoTuneFilter => "autoTuneFilter",
            Self::OneEuroFilter => "oneEuroFilter",
            Self::SuperPassbandFilter => "superPassbandFilter",
            Self::TruncatedBandpassFilter => "truncatedBandpassFilter",
            Self::JackAndJill => "jackAndJill",
            Self::QuotientTransform => "quotientTransform",
            Self::FourierSeriesAnalysis => "fourierSeriesAnalysis",
            Self::AmDetector => "amDetector",
            Self::FmDemodulator => "fmDemodulator",
            Self::ReversionIndex => "reversionIndex",
            Self::RelativeVigorIndex => "relativeVigorIndex",
            Self::ContinuationIndex => "continuationIndex",
            Self::EvenBetterSinewave => "evenBetterSinewave",
            Self::HilbertTransformerIndicator => "hilbertTransformerIndicator",
            Self::MesaStochastic => "mesaStochastic",
            Self::SwissArmyKnife => "swissArmyKnife",
            Self::FisherAdaptiveRelativeStrengthIndex => "fisherAdaptiveRelativeStrengthIndex",
            Self::FisherDeviationScaledOscillator => "fisherDeviationScaledOscillator",
            Self::InverseFisherAdaptiveStochastic => "inverseFisherAdaptiveStochastic",
            Self::InverseFisherCyberCycle => "inverseFisherCyberCycle",
            Self::DirectionalMovementHann => "directionalMovementHann",
            Self::RsiHann => "rsiHann",
            Self::RsiNet => "rsiNet",
            Self::RocketRsi => "rocketRsi",
            Self::MyRsi => "myRsi",
            Self::ModifiedRelativeStrengthIndex => "modifiedRelativeStrengthIndex",
            Self::AdaptiveRelativeStrengthIndex => "adaptiveRelativeStrengthIndex",
            Self::AdaptiveSuperSmoother => "adaptiveSuperSmoother",
            Self::AdaptiveStochastic => "adaptiveStochastic",
            Self::AdaptiveBandPassIndicator => "adaptiveBandPassIndicator",
            Self::AdaptiveCommodityChannelIndex => "adaptiveCommodityChannelIndex",
            Self::SwamiCommodityChannelIndex => "swamiCommodityChannelIndex",
            Self::SwamiRelativeStrengthIndex => "swamiRelativeStrengthIndex",
            Self::SwamiStochastic => "swamiStochastic",
            Self::SwamiAroon => "swamiAroon",
            Self::SwamiConvolution => "swamiConvolution",
            Self::SwamiMarketMode => "swamiMarketMode",
            Self::SwamiSwingWave => "swamiSwingWave",
            Self::ReverseEma => "reverseEma",
            Self::OnBalanceVolume => "onBalanceVolume",
            Self::UltimateOscillator => "ultimateOscillator",
            Self::WilliamsPercentR => "williamsPercentR",
            Self::NewMovingAverage => "newMovingAverage",
            Self::AdvanceDecline => "advanceDecline",
            Self::AdvanceDeclineOscillator => "advanceDeclineOscillator",
            Self::JurikAdaptiveRelativeTrendStrengthIndex => {
                "jurikAdaptiveRelativeTrendStrengthIndex"
            }
            Self::JurikAdaptiveZeroLagVelocity => "jurikAdaptiveZeroLagVelocity",
            Self::JurikCommodityChannelIndex => "jurikCommodityChannelIndex",
            Self::JurikCompositeFractalBehaviorIndex => "jurikCompositeFractalBehaviorIndex",
            Self::JurikDirectionalMovementIndex => "jurikDirectionalMovementIndex",
            Self::JurikFractalAdaptiveZeroLagVelocity => "jurikFractalAdaptiveZeroLagVelocity",
            Self::JurikMovingAverage => "jurikMovingAverage",
            Self::JurikRelativeTrendStrengthIndex => "jurikRelativeTrendStrengthIndex",
            Self::JurikTurningPointOscillator => "jurikTurningPointOscillator",
            Self::JurikWaveletSampler => "jurikWaveletSampler",
            Self::JurikZeroLagVelocity => "jurikZeroLagVelocity",
            Self::DoubleExponentialMovingAverage => "doubleExponentialMovingAverage",
            Self::TripleExponentialMovingAverage => "tripleExponentialMovingAverage",
            Self::KaufmanAdaptiveMovingAverage => "kaufmanAdaptiveMovingAverage",
            Self::T2ExponentialMovingAverage => "t2ExponentialMovingAverage",
            Self::T3ExponentialMovingAverage => "t3ExponentialMovingAverage",
            Self::Aroon => "aroon",
            Self::ChandeMomentumOscillator => "chandeMomentumOscillator",
            Self::StochasticRelativeStrengthIndex => "stochasticRelativeStrengthIndex",
            Self::AdaptiveTrendAndCycleFilter => "adaptiveTrendAndCycleFilter",
            Self::AverageDirectionalMovementIndex => "averageDirectionalMovementIndex",
            Self::AverageDirectionalMovementIndexRating => "averageDirectionalMovementIndexRating",
            Self::AverageTrueRange => "averageTrueRange",
            Self::DirectionalIndicatorMinus => "directionalIndicatorMinus",
            Self::DirectionalIndicatorPlus => "directionalIndicatorPlus",
            Self::DirectionalMovementIndex => "directionalMovementIndex",
            Self::DirectionalMovementMinus => "directionalMovementMinus",
            Self::DirectionalMovementPlus => "directionalMovementPlus",
            Self::NormalizedAverageTrueRange => "normalizedAverageTrueRange",
            Self::ParabolicStopAndReverse => "parabolicStopAndReverse",
            Self::RelativeStrengthIndex => "relativeStrengthIndex",
            Self::TrueRange => "trueRange",
            Self::GoertzelSpectrum => "goertzelSpectrum",
            Self::MaximumEntropySpectrum => "maximumEntropySpectrum",
            Self::FractalDimensionIndex => "fractalDimensionIndex",
            Self::FractalGraphDimensionIndex => "fractalGraphDimensionIndex",
            Self::FractalAdaptiveSimpleMovingAverage => "fractalAdaptiveSimpleMovingAverage",
            Self::FractalAdaptiveSimpleMovingAverage2 => "fractalAdaptiveSimpleMovingAverage2",
            Self::RescaledFractalAdaptiveSimpleMovingAverage => "rescaledFractalAdaptiveSimpleMovingAverage",
            Self::FractalBands => "fractalBands",
            Self::FractalBandsHybrideAdaptive => "fractalBandsHybrideAdaptive",
            Self::FractionalBands => "fractionalBands",
            Self::HurstDifference => "hurstDifference",
            Self::SchaffTrendCycle => "schaffTrendCycle",
            Self::AdaptiveExponentialMovingAverage => "adaptiveExponentialMovingAverage",
            Self::InstantaneousSineWavePeriod => "instantaneousSineWavePeriod",
            Self::PolynomialFitDerivative => "polynomialFitDerivative",
            Self::MexicanHatWavelet => "mexicanHatWavelet",
            Self::SincWaveletBandpass => "sincWaveletBandpass",
            Self::ModifiedExponentialMovingAverage => "modifiedExponentialMovingAverage",
            Self::VelocityCorrectedExponentialMovingAverage => "velocityCorrectedExponentialMovingAverage",
            Self::PolynomialForecast => "polynomialForecast",
            Self::ParabolicVertex => "parabolicVertex",
            Self::CubicVertex => "cubicVertex",
            Self::QuantumPriceLevels => "quantumPriceLevels",
            Self::MovingMiniMax => "movingMiniMax",
            Self::TrueStrengthIndex => "trueStrengthIndex",
            Self::ErgodicOscillator => "ergodicOscillator",
            Self::MeanDeviationIndex => "meanDeviationIndex",
            Self::MacdIndex => "macdIndex",
            Self::DoubleSmoothedMomenta => "doubleSmoothedMomenta",
            Self::CandlestickMomentumIndex => "candlestickMomentumIndex",
            Self::CandlestickStrengthIndex => "candlestickStrengthIndex",
            Self::StochasticMomentumIndex => "stochasticMomentumIndex",
            Self::DoubleSmoothedStochastic => "doubleSmoothedStochastic",
            Self::DirectionalTrendIndex => "directionalTrendIndex",
            Self::TickVolumeIndicator => "tickVolumeIndicator",
            Self::SlopeDivergenceTsiFilter => "slopeDivergenceTsiFilter",
            Self::AdxTypeFilter => "adxTypeFilter",
            Self::NonambiguousTrendFilter => "nonambiguousTrendFilter",
            Identifier::BartelsPeriodicityScore => "bartelsPeriodicityScore",
            Identifier::CompleteCycleScanner => "completeCycleScanner",
            Identifier::CompositeCycle => "compositeCycle",
            Identifier::CyclePhaseScore => "cyclePhaseScore",
            Identifier::CyclePolarity => "cyclePolarity",
            Identifier::CycleStrength => "cycleStrength",
            Identifier::CycleSwingMomentum => "cycleSwingMomentum",
            Identifier::CyclicSmoothedRelativeStrengthIndex => "cyclicSmoothedRelativeStrengthIndex",
            Identifier::DetrendedRhythmOscillators => "detrendedRhythmOscillators",
            Identifier::DominantMarketVibration => "dominantMarketVibration",
            Identifier::DynamicCycleExplorer => "dynamicCycleExplorer",
            Identifier::GoertzelCycleSpectrum => "goertzelCycleSpectrum",
            Identifier::HodrickPrescottSmoothingAndDetrending => "hodrickPrescottSmoothingAndDetrending",
            Identifier::MetonicRelativeStrengthIndex => "metonicRelativeStrengthIndex",
            Identifier::MetonicSentimentIndex => "metonicSentimentIndex",
            Identifier::MetonicWilliamsPercentR => "metonicWilliamsPercentR",
            Identifier::PhasingOscillator => "phasingOscillator",
            Identifier::LarsVonThienenZeroLagExponentialMovingAverage => "larsVonThienenZeroLagExponentialMovingAverage",

        }
    }

    /// Parses a camelCase string into an Identifier.
    pub fn from_str(s: &str) -> Option<Self> {
        match s {
            "absolutePriceOscillator" => Some(Self::AbsolutePriceOscillator),
            "exponentialMovingAverage" => Some(Self::ExponentialMovingAverage),
            "linearRegression" => Some(Self::LinearRegression),
            "momentum" => Some(Self::Momentum),
            "pearsonsCorrelationCoefficient" => Some(Self::PearsonsCorrelationCoefficient),
            "rateOfChange" => Some(Self::RateOfChange),
            "rateOfChangePercent" => Some(Self::RateOfChangePercent),
            "rateOfChangeRatio" => Some(Self::RateOfChangeRatio),
            "simpleMovingAverage" => Some(Self::SimpleMovingAverage),
            "standardDeviation" => Some(Self::StandardDeviation),
            "triangularMovingAverage" => Some(Self::TriangularMovingAverage),
            "variance" => Some(Self::Variance),
            "weightedMovingAverage" => Some(Self::WeightedMovingAverage),
            "arnaudLegouxMovingAverage" => Some(Self::ArnaudLegouxMovingAverage),
            "commodityChannelIndex" => Some(Self::CommodityChannelIndex),
            "moneyFlowIndex" => Some(Self::MoneyFlowIndex),
            "stochastic" => Some(Self::Stochastic),
            "movingAverageConvergenceDivergence" => Some(Self::MovingAverageConvergenceDivergence),
            "percentagePriceOscillator" => Some(Self::PercentagePriceOscillator),
            "balanceOfPower" => Some(Self::BalanceOfPower),
            "tripleExponentialMovingAverageOscillator" => {
                Some(Self::TripleExponentialMovingAverageOscillator)
            }
            "bollingerBands" => Some(Self::BollingerBands),
            "bollingerBandsTrend" => Some(Self::BollingerBandsTrend),
            "autoCorrelationIndicator" => Some(Self::AutoCorrelationIndicator),
            "autoCorrelationPeriodogram" => Some(Self::AutoCorrelationPeriodogram),
            "centerOfGravityOscillator" => Some(Self::CenterOfGravityOscillator),
            "combBandPassSpectrum" => Some(Self::CombBandPassSpectrum),
            "coronaSignalToNoiseRatio" => Some(Self::CoronaSignalToNoiseRatio),
            "coronaSpectrum" => Some(Self::CoronaSpectrum),
            "coronaSwingPosition" => Some(Self::CoronaSwingPosition),
            "coronaTrendVigor" => Some(Self::CoronaTrendVigor),
            "cyberCycle" => Some(Self::CyberCycle),
            "discreteFourierTransformSpectrum" => Some(Self::DiscreteFourierTransformSpectrum),
            "dominantCycle" => Some(Self::DominantCycle),
            "fractalAdaptiveMovingAverage" => Some(Self::FractalAdaptiveMovingAverage),
            "hilbertTransformerInstantaneousTrendLine" => {
                Some(Self::HilbertTransformerInstantaneousTrendLine)
            }
            "instantaneousTrendLine" => Some(Self::InstantaneousTrendLine),
            "mesaAdaptiveMovingAverage" => Some(Self::MesaAdaptiveMovingAverage),
            "roofingFilter" => Some(Self::RoofingFilter),
            "sineWave" => Some(Self::SineWave),
            "superSmoother" => Some(Self::SuperSmoother),
            "trendCycleMode" => Some(Self::TrendCycleMode),
            "zeroLagErrorCorrectingExponentialMovingAverage" => {
                Some(Self::ZeroLagErrorCorrectingExponentialMovingAverage)
            }
            "zeroLagExponentialMovingAverage" => Some(Self::ZeroLagExponentialMovingAverage),
            "transformedDiscreteFourierTransformSpectrum" => {
                Some(Self::TransformedDiscreteFourierTransformSpectrum)
            }
            "autoCorrelationHeatmap" => Some(Self::AutoCorrelationHeatmap),
            "roofedAutoCorrelationHeatmap" => Some(Self::RoofedAutoCorrelationHeatmap),
            "filterBankSpectrum" => Some(Self::FilterBankSpectrum),
            "griffithsSpectrum" => Some(Self::GriffithsSpectrum),
            "griffithsDominantCycle" => Some(Self::GriffithsDominantCycle),
            "griffithsPredictor" => Some(Self::GriffithsPredictor),
            "bandPassIndicator" => Some(Self::BandPassIndicator),
            "decycler" => Some(Self::Decycler),
            "decyclerOscillator" => Some(Self::DecyclerOscillator),
            "hurstCoefficient" => Some(Self::HurstCoefficient),
            "empiricalModeDecomposition" => Some(Self::EmpiricalModeDecomposition),
            "deviationScaledMovingAverage" => Some(Self::DeviationScaledMovingAverage),
            "deviationScaledOscillator" => Some(Self::DeviationScaledOscillator),
            "ultimateSmoother" => Some(Self::UltimateSmoother),
            "ultimateOscillatorEhlers" => Some(Self::UltimateOscillatorEhlers),
            "ultimateBands" => Some(Self::UltimateBands),
            "ultimateChannel" => Some(Self::UltimateChannel),
            "ultimateStrengthIndex" => Some(Self::UltimateStrengthIndex),
            "universalOscillator" => Some(Self::UniversalOscillator),
            "syntheticOscillator" => Some(Self::SyntheticOscillator),
            "elegantOscillator" => Some(Self::ElegantOscillator),
            "cyberneticOscillator" => Some(Self::CyberneticOscillator),
            "reflex" => Some(Self::Reflex),
            "trendflex" => Some(Self::Trendflex),
            "projectedMovingAverage" => Some(Self::ProjectedMovingAverage),
            "laguerreFilter" => Some(Self::LaguerreFilter),
            "laguerreOscillator" => Some(Self::LaguerreOscillator),
            "movingAverageDifference" => Some(Self::MovingAverageDifference),
            "movingAverageDifferenceHann" => Some(Self::MovingAverageDifferenceHann),
            "autoCorrelationReversals" => Some(Self::AutoCorrelationReversals),
            "correlationAngle" => Some(Self::CorrelationAngle),
            "correlationTrend" => Some(Self::CorrelationTrend),
            "vossPredictiveFilter" => Some(Self::VossPredictiveFilter),
            "recursiveMedianFilter" => Some(Self::RecursiveMedianFilter),
            "medianAverageAdaptiveFilter" => Some(Self::MedianAverageAdaptiveFilter),
            "autoTuneFilter" => Some(Self::AutoTuneFilter),
            "oneEuroFilter" => Some(Self::OneEuroFilter),
            "superPassbandFilter" => Some(Self::SuperPassbandFilter),
            "truncatedBandpassFilter" => Some(Self::TruncatedBandpassFilter),
            "jackAndJill" => Some(Self::JackAndJill),
            "quotientTransform" => Some(Self::QuotientTransform),
            "fourierSeriesAnalysis" => Some(Self::FourierSeriesAnalysis),
            "amDetector" => Some(Self::AmDetector),
            "fmDemodulator" => Some(Self::FmDemodulator),
            "reversionIndex" => Some(Self::ReversionIndex),
            "relativeVigorIndex" => Some(Self::RelativeVigorIndex),
            "continuationIndex" => Some(Self::ContinuationIndex),
            "evenBetterSinewave" => Some(Self::EvenBetterSinewave),
            "hilbertTransformerIndicator" => Some(Self::HilbertTransformerIndicator),
            "mesaStochastic" => Some(Self::MesaStochastic),
            "swissArmyKnife" => Some(Self::SwissArmyKnife),
            "fisherAdaptiveRelativeStrengthIndex" => Some(Self::FisherAdaptiveRelativeStrengthIndex),
            "fisherDeviationScaledOscillator" => Some(Self::FisherDeviationScaledOscillator),
            "inverseFisherAdaptiveStochastic" => Some(Self::InverseFisherAdaptiveStochastic),
            "inverseFisherCyberCycle" => Some(Self::InverseFisherCyberCycle),
            "directionalMovementHann" => Some(Self::DirectionalMovementHann),
            "rsiHann" => Some(Self::RsiHann),
            "rsiNet" => Some(Self::RsiNet),
            "rocketRsi" => Some(Self::RocketRsi),
            "myRsi" => Some(Self::MyRsi),
            "modifiedRelativeStrengthIndex" => Some(Self::ModifiedRelativeStrengthIndex),
            "adaptiveRelativeStrengthIndex" => Some(Self::AdaptiveRelativeStrengthIndex),
            "adaptiveSuperSmoother" => Some(Self::AdaptiveSuperSmoother),
            "adaptiveStochastic" => Some(Self::AdaptiveStochastic),
            "adaptiveBandPassIndicator" => Some(Self::AdaptiveBandPassIndicator),
            "adaptiveCommodityChannelIndex" => Some(Self::AdaptiveCommodityChannelIndex),
            "swamiCommodityChannelIndex" => Some(Self::SwamiCommodityChannelIndex),
            "swamiRelativeStrengthIndex" => Some(Self::SwamiRelativeStrengthIndex),
            "swamiStochastic" => Some(Self::SwamiStochastic),
            "swamiAroon" => Some(Self::SwamiAroon),
            "swamiConvolution" => Some(Self::SwamiConvolution),
            "swamiMarketMode" => Some(Self::SwamiMarketMode),
            "swamiSwingWave" => Some(Self::SwamiSwingWave),
            "reverseEma" => Some(Self::ReverseEma),
            "onBalanceVolume" => Some(Self::OnBalanceVolume),
            "ultimateOscillator" => Some(Self::UltimateOscillator),
            "williamsPercentR" => Some(Self::WilliamsPercentR),
            "newMovingAverage" => Some(Self::NewMovingAverage),
            "advanceDecline" => Some(Self::AdvanceDecline),
            "advanceDeclineOscillator" => Some(Self::AdvanceDeclineOscillator),
            "jurikAdaptiveRelativeTrendStrengthIndex" => {
                Some(Self::JurikAdaptiveRelativeTrendStrengthIndex)
            }
            "jurikAdaptiveZeroLagVelocity" => Some(Self::JurikAdaptiveZeroLagVelocity),
            "jurikCommodityChannelIndex" => Some(Self::JurikCommodityChannelIndex),
            "jurikCompositeFractalBehaviorIndex" => Some(Self::JurikCompositeFractalBehaviorIndex),
            "jurikDirectionalMovementIndex" => Some(Self::JurikDirectionalMovementIndex),
            "jurikFractalAdaptiveZeroLagVelocity" => {
                Some(Self::JurikFractalAdaptiveZeroLagVelocity)
            }
            "jurikMovingAverage" => Some(Self::JurikMovingAverage),
            "jurikRelativeTrendStrengthIndex" => Some(Self::JurikRelativeTrendStrengthIndex),
            "jurikTurningPointOscillator" => Some(Self::JurikTurningPointOscillator),
            "jurikWaveletSampler" => Some(Self::JurikWaveletSampler),
            "jurikZeroLagVelocity" => Some(Self::JurikZeroLagVelocity),
            "doubleExponentialMovingAverage" => Some(Self::DoubleExponentialMovingAverage),
            "tripleExponentialMovingAverage" => Some(Self::TripleExponentialMovingAverage),
            "kaufmanAdaptiveMovingAverage" => Some(Self::KaufmanAdaptiveMovingAverage),
            "t2ExponentialMovingAverage" => Some(Self::T2ExponentialMovingAverage),
            "t3ExponentialMovingAverage" => Some(Self::T3ExponentialMovingAverage),
            "aroon" => Some(Self::Aroon),
            "chandeMomentumOscillator" => Some(Self::ChandeMomentumOscillator),
            "stochasticRelativeStrengthIndex" => Some(Self::StochasticRelativeStrengthIndex),
            "adaptiveTrendAndCycleFilter" => Some(Self::AdaptiveTrendAndCycleFilter),
            "averageDirectionalMovementIndex" => Some(Self::AverageDirectionalMovementIndex),
            "averageDirectionalMovementIndexRating" => {
                Some(Self::AverageDirectionalMovementIndexRating)
            }
            "averageTrueRange" => Some(Self::AverageTrueRange),
            "directionalIndicatorMinus" => Some(Self::DirectionalIndicatorMinus),
            "directionalIndicatorPlus" => Some(Self::DirectionalIndicatorPlus),
            "directionalMovementIndex" => Some(Self::DirectionalMovementIndex),
            "directionalMovementMinus" => Some(Self::DirectionalMovementMinus),
            "directionalMovementPlus" => Some(Self::DirectionalMovementPlus),
            "normalizedAverageTrueRange" => Some(Self::NormalizedAverageTrueRange),
            "parabolicStopAndReverse" => Some(Self::ParabolicStopAndReverse),
            "relativeStrengthIndex" => Some(Self::RelativeStrengthIndex),
            "trueRange" => Some(Self::TrueRange),
            "goertzelSpectrum" => Some(Self::GoertzelSpectrum),
            "maximumEntropySpectrum" => Some(Self::MaximumEntropySpectrum),
            "fractalDimensionIndex" => Some(Self::FractalDimensionIndex),
            "fractalGraphDimensionIndex" => Some(Self::FractalGraphDimensionIndex),
            "fractalAdaptiveSimpleMovingAverage" => Some(Self::FractalAdaptiveSimpleMovingAverage),
            "fractalAdaptiveSimpleMovingAverage2" => Some(Self::FractalAdaptiveSimpleMovingAverage2),
            "rescaledFractalAdaptiveSimpleMovingAverage" => Some(Self::RescaledFractalAdaptiveSimpleMovingAverage),
            "fractalBands" => Some(Self::FractalBands),
            "fractalBandsHybrideAdaptive" => Some(Self::FractalBandsHybrideAdaptive),
            "fractionalBands" => Some(Self::FractionalBands),
            "hurstDifference" => Some(Self::HurstDifference),
            "schaffTrendCycle" => Some(Self::SchaffTrendCycle),
            "adaptiveExponentialMovingAverage" => Some(Self::AdaptiveExponentialMovingAverage),
            "instantaneousSineWavePeriod" => Some(Self::InstantaneousSineWavePeriod),
            "polynomialFitDerivative" => Some(Self::PolynomialFitDerivative),
            "mexicanHatWavelet" => Some(Self::MexicanHatWavelet),
            "sincWaveletBandpass" => Some(Self::SincWaveletBandpass),
            "modifiedExponentialMovingAverage" => Some(Self::ModifiedExponentialMovingAverage),
            "velocityCorrectedExponentialMovingAverage" => Some(Self::VelocityCorrectedExponentialMovingAverage),
            "polynomialForecast" => Some(Self::PolynomialForecast),
            "parabolicVertex" => Some(Self::ParabolicVertex),
            "cubicVertex" => Some(Self::CubicVertex),
            "quantumPriceLevels" => Some(Self::QuantumPriceLevels),
            "movingMiniMax" => Some(Self::MovingMiniMax),
            "trueStrengthIndex" => Some(Self::TrueStrengthIndex),
            "ergodicOscillator" => Some(Self::ErgodicOscillator),
            "meanDeviationIndex" => Some(Self::MeanDeviationIndex),
            "macdIndex" => Some(Self::MacdIndex),
            "doubleSmoothedMomenta" => Some(Self::DoubleSmoothedMomenta),
            "candlestickMomentumIndex" => Some(Self::CandlestickMomentumIndex),
            "candlestickStrengthIndex" => Some(Self::CandlestickStrengthIndex),
            "stochasticMomentumIndex" => Some(Self::StochasticMomentumIndex),
            "doubleSmoothedStochastic" => Some(Self::DoubleSmoothedStochastic),
            "directionalTrendIndex" => Some(Self::DirectionalTrendIndex),
            "tickVolumeIndicator" => Some(Self::TickVolumeIndicator),
            "slopeDivergenceTsiFilter" => Some(Self::SlopeDivergenceTsiFilter),
            "adxTypeFilter" => Some(Self::AdxTypeFilter),
            "nonambiguousTrendFilter" => Some(Self::NonambiguousTrendFilter),
            "bartelsPeriodicityScore" => Some(Identifier::BartelsPeriodicityScore),
            "completeCycleScanner" => Some(Identifier::CompleteCycleScanner),
            "compositeCycle" => Some(Identifier::CompositeCycle),
            "cyclePhaseScore" => Some(Identifier::CyclePhaseScore),
            "cyclePolarity" => Some(Identifier::CyclePolarity),
            "cycleStrength" => Some(Identifier::CycleStrength),
            "cycleSwingMomentum" => Some(Identifier::CycleSwingMomentum),
            "cyclicSmoothedRelativeStrengthIndex" => Some(Identifier::CyclicSmoothedRelativeStrengthIndex),
            "detrendedRhythmOscillators" => Some(Identifier::DetrendedRhythmOscillators),
            "dominantMarketVibration" => Some(Identifier::DominantMarketVibration),
            "dynamicCycleExplorer" => Some(Identifier::DynamicCycleExplorer),
            "goertzelCycleSpectrum" => Some(Identifier::GoertzelCycleSpectrum),
            "hodrickPrescottSmoothingAndDetrending" => Some(Identifier::HodrickPrescottSmoothingAndDetrending),
            "metonicRelativeStrengthIndex" => Some(Identifier::MetonicRelativeStrengthIndex),
            "metonicSentimentIndex" => Some(Identifier::MetonicSentimentIndex),
            "metonicWilliamsPercentR" => Some(Identifier::MetonicWilliamsPercentR),
            "phasingOscillator" => Some(Identifier::PhasingOscillator),
            "larsVonThienenZeroLagExponentialMovingAverage" => Some(Identifier::LarsVonThienenZeroLagExponentialMovingAverage),
            _ => None,
        }
    }
}

impl std::fmt::Display for Identifier {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(self.as_str())
    }
}
