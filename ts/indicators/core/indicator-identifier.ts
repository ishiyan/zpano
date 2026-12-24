/** Enumerates indicators. */
export enum IndicatorIdentifier {

    // ── common ────────────────────────────────────────────────────────────

    /** Identifies the __Absolute Price Oscillator__ (APO) indicator. */
    AbsolutePriceOscillator,

    /** Identifies the __Exponential Moving Average__ (EMA) indicator. */
    ExponentialMovingAverage,

    /** Identifies the __Linear Regression__ (LINREG) indicator. */
    LinearRegression,

    /** Identifies the __Momentum__ (MOM) indicator. */
    Momentum,

    /** Identifies __Pearson's Correlation Coefficient__ (CORREL) indicator. */
    PearsonsCorrelationCoefficient,

    /** Identifies the __Rate of Change__ (ROC) indicator. */
    RateOfChange,

    /** Identifies the __Rate of Change Percent__ (ROCP) indicator. */
    RateOfChangePercent,

    /** Identifies the __Rate of Change Ratio__ (ROCR / ROCR100) indicator. */
    RateOfChangeRatio,

    /** Identifies the __Simple Moving Average__ (SMA) indicator. */
    SimpleMovingAverage,

    /** Identifies the __Standard Deviation__ (STDEV) indicator. */
    StandardDeviation,

    /** Identifies the __Triangular Moving Average__ (TRIMA) indicator. */
    TriangularMovingAverage,

    /** Identifies the __Variance__ (VAR) indicator. */
    Variance,

    /** Identifies the __Weighted Moving Average__ (WMA) indicator. */
    WeightedMovingAverage,

    // ── arnaud legoux ──────────────────────────────────────────────────────

    /** Identifies the Arnaud Legoux __Moving Average__ (ALMA) indicator. */
    ArnaudLegouxMovingAverage,

    // ── donald lambert ─────────────────────────────────────────────────────

    /** Identifies Donald Lambert's __Commodity Channel Index__ (CCI) indicator. */
    CommodityChannelIndex,

    // ── gene quong ─────────────────────────────────────────────────────────

    /** Identifies Gene Quong's __Money Flow Index__ (MFI) indicator. */
    MoneyFlowIndex,

    // ── george lane ────────────────────────────────────────────────────────

    /** Identifies George Lane's __Stochastic Oscillator__ (STOCH) indicator. */
    Stochastic,

    // ── gerald appel ───────────────────────────────────────────────────────

    /** Identifies Gerald Appel's __Moving Average Convergence Divergence__ (MACD) indicator. */
    MovingAverageConvergenceDivergence,

    /** Identifies Gerald Appel's __Percentage Price Oscillator__ (PPO) indicator. */
    PercentagePriceOscillator,

    // ── igor livshin ───────────────────────────────────────────────────────

    /** Identifies Igor Livshin's __Balance of Power__ (BOP) indicator. */
    BalanceOfPower,

    // ── jack hutson ────────────────────────────────────────────────────────

    /** Identifies Jack Hutson's __Triple Exponential Moving Average Oscillator__ (TRIX) indicator. */
    TripleExponentialMovingAverageOscillator,

    // ── john bollinger ─────────────────────────────────────────────────────

    /** Identifies the __Bollinger Bands__ (BB) indicator. */
    BollingerBands,

    /** Identifies John Bollinger's __Bollinger Bands Trend__ (BBTrend) indicator. */
    BollingerBandsTrend,

    // ── john ehlers ────────────────────────────────────────────────────────

    /** Identifies the Ehlers __Autocorrelation Indicator__ (ACI) heatmap, a bank of Pearson
     * correlation coefficients between the current filtered series and a lagged copy of itself,
     * following EasyLanguage listing 8-2. */
    AutoCorrelationIndicator,

    /** Identifies the Ehlers __Autocorrelation Periodogram__ (ACP) heatmap, a discrete Fourier
     * transform of the autocorrelation function over a configurable cycle-period range, following
     * EasyLanguage listing 8-3. */
    AutoCorrelationPeriodogram,

    /** Identifies the Ehler's __Center of Gravity Oscillator__ (COG) indicator. */
    CenterOfGravityOscillator,

    /** Identifies the Ehlers __Comb Band-Pass Spectrum__ (CBPS) heatmap indicator, a bank of 2-pole
     * band-pass filters (one per cycle period) fed by a Butterworth highpass + Super Smoother
     * pre-filter cascade, following EasyLanguage listing 10-1. */
    CombBandPassSpectrum,

    /** Identifies the Ehlers __Corona Signal To Noise Ratio__ (CSNR) heatmap indicator, exposing the intensity
     * raster heatmap column and the current SNR mapped into the parameter range. */
    CoronaSignalToNoiseRatio,

    /** Identifies the Ehlers __Corona Spectrum__ (CSPECT) heatmap indicator, exposing the dB heatmap column,
     * the weighted dominant cycle estimate and its 5-sample median. */
    CoronaSpectrum,

    /** Identifies the Ehlers __Corona Swing Position__ (CSWING) heatmap indicator, exposing the intensity raster
     * heatmap column and the current swing position mapped into the parameter range. */
    CoronaSwingPosition,

    /** Identifies the Ehlers __Corona Trend Vigor__ (CTV) heatmap indicator, exposing the intensity raster heatmap
     * column and the current trend vigor scaled into the parameter range. */
    CoronaTrendVigor,

    /** Identifies the Ehler's __Cyber Cycle__ (CC) indicator. */
    CyberCycle,

    /** Identifies the Ehlers __Discrete Fourier Transform Spectrum__ (DFTPS) heatmap indicator, a
     * mean-subtracted DFT power spectrum over a configurable cycle-period range. */
    DiscreteFourierTransformSpectrum,

    /** Identifies the Ehler's __Dominant Cycle__ (DC) indicator, exposing raw period, smoothed period and phase. */
    DominantCycle,

    /** Identifies the Ehler's __Fractal Adaptive Moving Average__ (FRAMA) indicator. */
    FractalAdaptiveMovingAverage,

    /** Identifies the Ehlers __Hilbert Transformer Instantaneous Trend Line__ (HTITL) indicator, exposing trend value and dominant cycle period. */
    HilbertTransformerInstantaneousTrendLine,

    /** Identifies the Ehler's __Instantaneous Trend Line__ (iTrend) indicator. */
    InstantaneousTrendLine,

    /** Identifies the Ehler's __MESA Adaptive Moving Average__ (MAMA) indicator. */
    MesaAdaptiveMovingAverage,

    /** Identifies the Ehler's __Roofing Filter__ indicator. */
    RoofingFilter,

    /** Identifies the Ehlers __Sine Wave__ (SW) indicator, exposing sine value, lead sine, band, dominant cycle period and phase. */
    SineWave,

    /** Identifies the Ehler's __Super Smoother__ (SS) indicator. */
    SuperSmoother,

    /** Identifies the Ehlers __Trend / Cycle Mode__ (TCM) indicator, exposing the trend/cycle value (+1 in trend, −1 in cycle),
     * trend/cycle mode flags, instantaneous trend line, sine wave, lead sine wave, dominant cycle period and phase. */
    TrendCycleMode,

    /** Identifies the Ehler's __Zero-lag Error-Correcting Exponential Moving Average__ (ZECEMA) indicator. */
    ZeroLagErrorCorrectingExponentialMovingAverage,

    /** Identifies the Ehler's __Zero-lag Exponential Moving Average__ (ZEMA) indicator. */
    ZeroLagExponentialMovingAverage,

    /** Identifies Ehlers' __Transformed Discrete Fourier Transform Spectrum__ (TDFTS) indicator. */
    TransformedDiscreteFourierTransformSpectrum = 138,

    /** Identifies Ehlers' __Autocorrelation Heatmap__ (ACH) indicator. */
    AutoCorrelationHeatmap = 139,

    /** Identifies Ehlers' __Roofed Autocorrelation Heatmap__ (RACH) indicator. */
    RoofedAutoCorrelationHeatmap = 140,

    /** Identifies Ehlers' __Filter Bank Spectrum__ (FBS) indicator. */
    FilterBankSpectrum = 141,

    /** Identifies Ehlers' __Griffiths Spectrum__ (GS) indicator. */
    GriffithsSpectrum = 142,

    /** Identifies Ehlers' __Griffiths Dominant Cycle__ (GDC) indicator. */
    GriffithsDominantCycle = 143,

    /** Identifies Ehlers' __Griffiths Predictor__ (GP) indicator. */
    GriffithsPredictor = 144,

    /** Identifies Ehlers' __Band-Pass Indicator__ (BPI). */
    BandPassIndicator = 145,

    /** Identifies Ehlers' __Decycler__ (DCCL) indicator. */
    Decycler = 146,

    /** Identifies Ehlers' __Decycler Oscillator__ (DCCLOSC) indicator. */
    DecyclerOscillator = 147,

    /** Identifies Ehlers' __Hurst Coefficient__ (HURST) indicator. */
    HurstCoefficient = 148,

    /** Identifies Ehlers' __Empirical Mode Decomposition__ (EMD) indicator. */
    EmpiricalModeDecomposition = 149,

    /** Identifies Ehlers' __Deviation-Scaled Moving Average__ (DSMA) indicator. */
    DeviationScaledMovingAverage = 150,

    /** Identifies Ehlers' __Deviation-Scaled Oscillator__ (DSOSC) indicator. */
    DeviationScaledOscillator = 151,

    /** Identifies Ehlers' __Ultimate Smoother__ (ULSM) indicator. */
    UltimateSmoother = 152,

    /** Identifies Ehlers' __Ultimate Oscillator__ (ULOSC) indicator. */
    UltimateOscillatorEhlers = 153,

    /** Identifies Ehlers' __Ultimate Bands__ (ULB) indicator. */
    UltimateBands = 154,

    /** Identifies Ehlers' __Ultimate Channel__ (ULCH) indicator. */
    UltimateChannel = 155,

    /** Identifies Ehlers' __Ultimate Strength Index__ (ULSI) indicator. */
    UltimateStrengthIndex = 156,

    /** Identifies Ehlers' __Universal Oscillator__ (UNOSC) indicator. */
    UniversalOscillator = 157,

    /** Identifies Ehlers' __Synthetic Oscillator__ (SYOSC) indicator. */
    SyntheticOscillator = 158,

    /** Identifies Ehlers' __Elegant Oscillator__ (ELOSC) indicator. */
    ElegantOscillator = 159,

    /** Identifies Ehlers' __Cybernetic Oscillator__ (CYOSC) indicator. */
    CyberneticOscillator = 160,

    /** Identifies Ehlers' __Reflex__ (REFL) indicator. */
    Reflex = 161,

    /** Identifies Ehlers' __Trendflex__ (TRFL) indicator. */
    Trendflex = 162,

    /** Identifies Ehlers' __Projected Moving Average__ (PMA) indicator. */
    ProjectedMovingAverage = 163,

    /** Identifies Ehlers' __Laguerre Filter__ (LGFIL) indicator. */
    LaguerreFilter = 164,

    /** Identifies Ehlers' __Laguerre Oscillator__ (LGOSC) indicator. */
    LaguerreOscillator = 165,

    /** Identifies Ehlers' __Moving Average Difference__ (MAD) indicator. */
    MovingAverageDifference = 166,

    /** Identifies Ehlers' __Moving Average Difference-Hann__ (MADH) indicator. */
    MovingAverageDifferenceHann = 167,

    /** Identifies Ehlers' __Autocorrelation Reversals__ (ACR) indicator. */
    AutoCorrelationReversals = 168,

    /** Identifies Ehlers' __Correlation Angle__ (CORA) indicator. */
    CorrelationAngle = 169,

    /** Identifies Ehlers' __Correlation Trend__ (CORT) indicator. */
    CorrelationTrend = 170,

    /** Identifies Ehlers' __Voss Predictive Filter__ (VOSS) indicator. */
    VossPredictiveFilter = 171,

    /** Identifies Ehlers' __Recursive Median Filter__ (RMF) indicator. */
    RecursiveMedianFilter = 172,

    /** Identifies Ehlers' __Median-Average Adaptive Filter__ (MAAF) indicator. */
    MedianAverageAdaptiveFilter = 173,

    /** Identifies Ehlers' __AutoTune Filter__ (AUTF) indicator. */
    AutoTuneFilter = 174,

    /** Identifies Ehlers' __One Euro Filter__ (OEF) indicator. */
    OneEuroFilter = 175,

    /** Identifies Ehlers' __Super Passband Filter__ (SPBF) indicator. */
    SuperPassbandFilter = 176,

    /** Identifies Ehlers' __Truncated Bandpass Filter__ (TBPF) indicator. */
    TruncatedBandpassFilter = 177,

    /** Identifies Ehlers' __Jack and Jill__ (JNJ) indicator. */
    JackAndJill = 178,

    /** Identifies Ehlers' __Quotient Transform__ (QUOTR) indicator. */
    QuotientTransform = 179,

    /** Identifies Ehlers' Fourier Series Analysis (FSA) indicator. */
    FourierSeriesAnalysis = 180,

    /** Identifies Ehlers' AM Detector (AMD) indicator. */
    AmDetector = 181,

    /** Identifies Ehlers' FM Demodulator (FMD) indicator. */
    FmDemodulator = 182,

    /** Identifies Ehlers' Reversion Index (REVI) indicator. */
    ReversionIndex = 183,

    /** Identifies Ehlers' Relative Vigor Index (RVI) indicator. */
    RelativeVigorIndex = 184,

    /** Identifies Ehlers' Continuation Index (CONI) indicator. */
    ContinuationIndex = 185,

    /** Identifies Ehlers' Even Better Sinewave (EBS) indicator. */
    EvenBetterSinewave = 186,

    /** Identifies Ehlers' Hilbert Transformer Indicator (HTI). */
    HilbertTransformerIndicator = 187,

    /** Identifies Ehlers' __MESA Stochastic__ (MESTO) indicator. */
    MesaStochastic = 188,

    /** Identifies Ehlers' Swiss Army Knife (SAKN). */
    SwissArmyKnife = 189,

    /** Identifies Ehlers' Fisher Adaptive Relative Strength Index (FARSI). */
    FisherAdaptiveRelativeStrengthIndex = 190,

    /** Identifies Ehlers' Fisher Deviation-Scaled Oscillator (FDSO). */
    FisherDeviationScaledOscillator = 191,

    /** Identifies Ehlers' Inverse Fisher Adaptive Stochastic (IFAST). */
    InverseFisherAdaptiveStochastic = 192,

    /** Identifies Ehlers' Inverse Fisher Cyber Cycle (IFCC). */
    InverseFisherCyberCycle = 193,

    /** Identifies Ehlers' Directional Movement Hann (DMH). */
    DirectionalMovementHann = 194,

    /** Identifies Ehlers' RSI with Hann windowing (RSIH). */
    RsiHann = 195,

    /** Identifies Ehlers' RSI with Noise Elimination Technology (RSIN). */
    RsiNet = 196,

    /** Identifies Ehlers' Rocket RSI (RORSI). */
    RocketRsi = 197,

    /** Identifies Ehlers' My RSI (MYRSI). */
    MyRsi = 198,

    /** Identifies Ehlers' Modified Relative Strength Index (MODRSI). */
    ModifiedRelativeStrengthIndex = 199,

    /** Identifies Ehlers' Adaptive Relative Strength Index (ADARSI). */
    AdaptiveRelativeStrengthIndex = 200,

    /** Identifies Ehlers' Adaptive SuperSmoother (ADASUS). */
    AdaptiveSuperSmoother = 201,

    /** Identifies Ehlers' Adaptive Stochastic (ADASTO). */
    AdaptiveStochastic = 202,

    /** Identifies Ehlers’ Adaptive Band-Pass Indicator (ADABPI). */
    AdaptiveBandPassIndicator = 203,

    /** Identifies Ehlers' Adaptive Commodity Channel Index (ADACCI). */
    AdaptiveCommodityChannelIndex = 204,

    /** Identifies Ehlers' Swami Commodity Channel Index (SWACCI). */
    SwamiCommodityChannelIndex = 205,

    /** Identifies Ehlers' Swami Relative Strength Index (SWARSI). */
    SwamiRelativeStrengthIndex = 206,

    /** Identifies Ehlers' Swami Stochastic (SWASTO). */
    SwamiStochastic = 207,

    /** Identifies Ehlers' Swami Aroon (SWAARO). */
    SwamiAroon = 208,

    /** Identifies Ehlers' Swami Convolution (SWACON). */
    SwamiConvolution = 209,

    /** Identifies Ehlers' Swami Market Mode (SWAMAM). */
    SwamiMarketMode = 210,

    /** Identifies Ehlers' Swami Swing Wave (SWASW). */
    SwamiSwingWave = 211,

    /** Identifies Ehlers' Reverse EMA (REEMA). */
    ReverseEma = 212,

    // ── joseph granville ───────────────────────────────────────────────────

    /** Identifies Joseph Granville's __On-Balance Volume__ (OBV) indicator. */
    OnBalanceVolume = 44,

    // ── larry williams ─────────────────────────────────────────────────────

    /** Identifies Larry Williams' __Ultimate Oscillator__ (ULTOSC) indicator. */
    UltimateOscillator,

    /** Identifies Larry Williams' __Williams %R__ (WILL%R) indicator. */
    WilliamsPercentR,


    // ── Lars von Thienen research ──
    /** bartels-periodicity-score research indicator. */
    BartelsPeriodicityScore = 120,
    /** complete-cycle-scanner research indicator. */
    CompleteCycleScanner = 121,
    /** composite-cycle research indicator. */
    CompositeCycle = 122,
    /** cycle-phase-score research indicator. */
    CyclePhaseScore = 123,
    /** cycle-polarity research indicator. */
    CyclePolarity = 124,
    /** cycle-strength research indicator. */
    CycleStrength = 125,
    /** cycle-swing-momentum research indicator. */
    CycleSwingMomentum = 126,
    /** cyclic-smoothed-relative-strength-index research indicator. */
    CyclicSmoothedRelativeStrengthIndex = 127,
    /** detrended-rhythm-oscillators research indicator. */
    DetrendedRhythmOscillators = 128,
    /** dominant-market-vibration research indicator. */
    DominantMarketVibration = 129,
    /** dynamic-cycle-explorer research indicator. */
    DynamicCycleExplorer = 130,
    /** goertzel-cycle-spectrum research indicator. */
    GoertzelCycleSpectrum = 131,
    /** hodrick-prescott-smoothing-and-detrending research indicator. */
    HodrickPrescottSmoothingAndDetrending = 132,
    /** metonic-relative-strength-index research indicator. */
    MetonicRelativeStrengthIndex = 133,
    /** metonic-sentiment-index research indicator. */
    MetonicSentimentIndex = 134,
    /** metonic-williams-percent-r research indicator. */
    MetonicWilliamsPercentR = 135,
    /** phasing-oscillator research indicator. */
    PhasingOscillator = 136,
    /** zero-lag-exponential-moving-average research indicator. */
    LarsVonThienenZeroLagExponentialMovingAverage = 137,


    // ── manfred durschner ──────────────────────────────────────────────────

    /** Identifies the New Moving Average (NMA) indicator by Dürschner. */
    NewMovingAverage = 47,

    // ── marc chaikin ───────────────────────────────────────────────────────

    /** Identifies Marc Chaikin's __Advance-Decline__ (A/D) indicator. */
    AdvanceDecline,

    /** Identifies Marc Chaikin's __Advance-Decline Oscillator__ (ADOSC) indicator. */
    AdvanceDeclineOscillator,

    // ── mark jurik ─────────────────────────────────────────────────────────

    /** Identifies the Jurik __Adaptive Relative Trend Strength Index__ (JARSX) indicator. */
    JurikAdaptiveRelativeTrendStrengthIndex,

    /** Identifies the Jurik __Adaptive Zero Lag Velocity__ (JAVEL) indicator. */
    JurikAdaptiveZeroLagVelocity,

    /** Identifies the Jurik __Commodity Channel Index__ (JCCX) indicator. */
    JurikCommodityChannelIndex,

    /** Identifies the Jurik __Composite Fractal Behavior Index__ (CFB) indicator. */
    JurikCompositeFractalBehaviorIndex,

    /** Identifies the Jurik __Directional Movement Index__ (DMX) indicator. */
    JurikDirectionalMovementIndex,

    /** Identifies the Jurik __Fractal Adaptive Zero Lag Velocity__ (JVELCFB) indicator. */
    JurikFractalAdaptiveZeroLagVelocity,

    /** Identifies the Jurik __Moving Average__ (JMA) indicator. */
    JurikMovingAverage,

    /** Identifies the Jurik __Relative Trend Strength Index__ (RSX) indicator. */
    JurikRelativeTrendStrengthIndex,

    /** Identifies the Jurik __Turning Point Oscillator__ (JTPO) indicator. */
    JurikTurningPointOscillator,

    /** Identifies the Jurik __Wavelet Sampler__ (WAV) indicator. */
    JurikWaveletSampler,

    /** Identifies the Jurik __Zero Lag Velocity__ (VEL) indicator. */
    JurikZeroLagVelocity,

    // ── patrick mulloy ─────────────────────────────────────────────────────

    /** Identifies the __Double Exponential Moving Average__ (DEMA) indicator. */
    DoubleExponentialMovingAverage,

    /** Identifies the __Triple Exponential Moving Average__ (TEMA) indicator. */
    TripleExponentialMovingAverage,

    // ── perry kaufman ──────────────────────────────────────────────────────

    /** Identifies the __Kaufman Adaptive Moving Average__ (KAMA) indicator. */
    KaufmanAdaptiveMovingAverage,

    // ── tim tillson ────────────────────────────────────────────────────────

    /** Identifies the __T2 Exponential Moving Average__ (T2EMA) indicator. */
    T2ExponentialMovingAverage,

    /** Identifies the __T3 Exponential Moving Average__ (T3EMA) indicator. */
    T3ExponentialMovingAverage,

    // ── tushar chande ──────────────────────────────────────────────────────

    /** Identifies Tushar Chande's __Aroon__ (AROON) indicator. */
    Aroon,

    /** Identifies the __Chande Momentum Oscillator__ (CMO) indicator. */
    ChandeMomentumOscillator,

    /** Identifies Tushar Chande's __Stochastic Relative Strength Index__ (STOCHRSI) indicator. */
    StochasticRelativeStrengthIndex,

    // ── vladimir kravchuk ──────────────────────────────────────────────────

    /** Identifies Vladimir Kravchuk's __Adaptive Trend and Cycle Filter__ (ATCF) suite: a bank of five FIR filters
     * (FATL, SATL, RFTL, RSTL, RBCI) plus three composites (FTLM, STLM, PCCI) applied to a single input series. */
    AdaptiveTrendAndCycleFilter,

    // ── welles wilder ──────────────────────────────────────────────────────

    /** Identifies Welles Wilder's __Average Directional Movement Index__ (ADX) indicator. */
    AverageDirectionalMovementIndex,

    /** Identifies Welles Wilder's __Average Directional Movement Index Rating__ (ADXR) indicator. */
    AverageDirectionalMovementIndexRating,

    /** Identifies Welles Wilder's __Average True Range__ (ATR) indicator. */
    AverageTrueRange,

    /** Identifies Welles Wilder's __Directional Indicator Minus__ (-DI) indicator. */
    DirectionalIndicatorMinus,

    /** Identifies Welles Wilder's __Directional Indicator Plus__ (+DI) indicator. */
    DirectionalIndicatorPlus,

    /** Identifies Welles Wilder's __Directional Movement Index__ (DX) indicator. */
    DirectionalMovementIndex,

    /** Identifies Welles Wilder's __Directional Movement Minus__ (-DM) indicator. */
    DirectionalMovementMinus,

    /** Identifies Welles Wilder's __Directional Movement Plus__ (+DM) indicator. */
    DirectionalMovementPlus,

    /** Identifies Welles Wilder's __Normalized Average True Range__ (NATR) indicator. */
    NormalizedAverageTrueRange,

    /** Identifies Welles Wilder's __Parabolic Stop And Reverse__ (SAR) indicator. */
    ParabolicStopAndReverse,

    /** Identifies the __Relative Strength Index__ (RSI) indicator. */
    RelativeStrengthIndex,

    /** Identifies Welles Wilder's __True Range__ (TR) indicator. */
    TrueRange,

    // ── custom ────────────────────────────────────────────────────────────

    /** Identifies the __Goertzel power spectrum__ (GOERTZEL) indicator. */
    GoertzelSpectrum,

    /** Identifies the __Maximum Entropy Spectrum__ (MESPECT) heatmap indicator, a Burg maximum-entropy
     * auto-regressive power spectrum over a configurable cycle-period range. */
    MaximumEntropySpectrum,

    // ── jean-philippe poton ───────────────────────────────────────────────

    /** Identifies the __Fractal Dimension Index__ (FDI) indicator. */
    FractalDimensionIndex,

    /** Identifies the __Fractal Graph Dimension Index__ (FGDI) indicator. */
    FractalGraphDimensionIndex,

    /** Identifies the __Fractal Adaptive Simple Moving Average__ (FRASMA) indicator. */
    FractalAdaptiveSimpleMovingAverage,

    /** Identifies the __Fractal Adaptive Simple Moving Average 2__ (FRASMA2) indicator. */
    FractalAdaptiveSimpleMovingAverage2,

    /** Identifies the __Rescaled Fractal Adaptive Simple Moving Average__ (RSFRASMA) indicator. */
    RescaledFractalAdaptiveSimpleMovingAverage,

    /** Identifies the __Fractal Bands__ (FBAN) indicator. */
    FractalBands,

    /** Identifies the __Fractal Bands Hybride Adaptive__ (FBANHA) indicator. */
    FractalBandsHybrideAdaptive,

    /** Identifies the __Fractional Bands__ (FCTBAN) indicator. */
    FractionalBands,

    /** Identifies the __Hurst Difference__ (HURDIF) indicator. */
    HurstDifference,

    // ── doug schaff ───────────────────────────────────────────────────────

    /** Identifies the Doug Schaff __Schaff Trend Cycle__ (STC) indicator. */
    SchaffTrendCycle,

    // ── don mak ───────────────────────────────────────────────────────────

    /** Identifies the Don Mak __Adaptive Exponential Moving Average__ (AEMA) indicator. */
    AdaptiveExponentialMovingAverage,

    /** Identifies the Don Mak __Instantaneous Sine Wave Period__ (ISWP) indicator. */
    InstantaneousSineWavePeriod,

    /** Identifies the Don Mak __Polynomial Fit Derivative__ (PFD) indicator. */
    PolynomialFitDerivative,

    /** Identifies the Don Mak __Mexican Hat Wavelet__ (MHW) indicator. */
    MexicanHatWavelet,

    /** Identifies the Don Mak __Sinc Wavelet Band-Pass__ (SWB) indicator. */
    SincWaveletBandpass,

    /** Identifies the Don Mak __Modified Exponential Moving Average__ (MEMA) indicator. */
    ModifiedExponentialMovingAverage,

    /** Identifies the Don Mak __Velocity-Corrected Exponential Moving Average__ (VCEMA) indicator. */
    VelocityCorrectedExponentialMovingAverage,

    /** Identifies the Don Mak __Polynomial Forecast__ (POF) indicator. */
    PolynomialForecast,

    /** Identifies the Don Mak __Parabolic Vertex__ (PVTX) indicator. */
    ParabolicVertex,

    /** Identifies the Don Mak __Cubic Vertex__ (CVTX) indicator. */
    CubicVertex,

    // ── raymond lee ───────────────────────────────────────────────────────

    /** Identifies the Raymond Lee __Quantum Price Levels__ (QPL) indicator. */
    QuantumPriceLevels,

    // ── zurab silagadze ───────────────────────────────────────────────────

    /** Identifies the Zurab Silagadze __Moving Mini-Max__ (MMM) indicator. */
    MovingMiniMax,

    // ── william blau ───────────────────────────────────────────────────────

    /** Identifies the William Blau __True Strength Index__ (TSI) indicator. */
    TrueStrengthIndex,

    /** Identifies the William Blau __Ergodic Oscillator__ (ERGODIC) indicator. */
    ErgodicOscillator,

    /** Identifies the William Blau __Mean Deviation Index__ (MDI) indicator. */
    MeanDeviationIndex,

    /** Identifies the William Blau __MACD Index__ (MACDI) indicator. */
    MacdIndex,

    /** Identifies the William Blau __Double-Smoothed Momenta__ (DM) indicator. */
    DoubleSmoothedMomenta,

    /** Identifies the William Blau __Candlestick Momentum Index__ (CMI) indicator. */
    CandlestickMomentumIndex,

    /** Identifies the William Blau __Candlestick Strength Index__ (CSI) indicator. */
    CandlestickStrengthIndex,

    /** Identifies the William Blau __Stochastic Momentum Index__ (SMI) indicator. */
    StochasticMomentumIndex,

    /** Identifies the William Blau __Double Smoothed Stochastic__ (DSS) indicator. */
    DoubleSmoothedStochastic,

    /** Identifies the William Blau __Directional Trend Index__ (DTI) indicator. */
    DirectionalTrendIndex,

    /** Identifies the William Blau __Tick Volume Indicator__ (TVI) indicator. */
    TickVolumeIndicator,

    /** Identifies the William Blau __Slope Divergence TSI Filter__ (SDTSI) indicator. */
    SlopeDivergenceTsiFilter,

    /** Identifies the William Blau __ADX-Type Filter__ (ATF) indicator. */
    AdxTypeFilter,

    /** Identifies the William Blau __Nonambiguous Trend Filter__ (NTF) indicator. */
    NonambiguousTrendFilter,
}
