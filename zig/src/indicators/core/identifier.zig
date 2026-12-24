/// Identifies an indicator by enumerating all implemented indicators.
/// Values are 0-based.
pub const Identifier = enum(u8) {

    // ── common ────────────────────────────────────────────────────────────
    /// Identifies the Absolute Price Oscillator (APO) indicator.
    absolute_price_oscillator = 0,
    /// Identifies the Exponential Moving Average (EMA) indicator.
    exponential_moving_average = 1,
    /// Identifies the Linear Regression (LINEARREG) indicator.
    linear_regression = 2,
    /// Identifies the Momentum (MOM) indicator.
    momentum = 3,
    /// Identifies the Pearson's Correlation Coefficient (CORREL) indicator.
    pearsons_correlation_coefficient = 4,
    /// Identifies the Rate of Change (ROC) indicator.
    rate_of_change = 5,
    /// Identifies the Rate of Change Percent (ROCP) indicator.
    rate_of_change_percent = 6,
    /// Identifies the Rate of Change Ratio (ROCR / ROCR100) indicator.
    rate_of_change_ratio = 7,
    /// Identifies the Simple Moving Average (SMA) indicator.
    simple_moving_average = 8,
    /// Identifies the Standard Deviation (STDEV) indicator.
    standard_deviation = 9,
    /// Identifies the Triangular Moving Average (TRIMA) indicator.
    triangular_moving_average = 10,
    /// Identifies the Variance (VAR) indicator.
    variance = 11,
    /// Identifies the Weighted Moving Average (WMA) indicator.
    weighted_moving_average = 12,

    // ── arnaud legoux ──────────────────────────────────────────────────────
    /// Identifies the Arnaud Legoux Moving Average (ALMA) indicator.
    arnaud_legoux_moving_average = 13,

    // ── donald lambert ─────────────────────────────────────────────────────
    /// Identifies the Donald Lambert Commodity Channel Index (CCI) indicator.
    commodity_channel_index = 14,

    // ── gene quong ─────────────────────────────────────────────────────────
    /// Identifies the Gene Quong Money Flow Index (MFI) indicator.
    money_flow_index = 15,

    // ── george lane ────────────────────────────────────────────────────────
    /// Identifies the George Lane Stochastic Oscillator (STOCH) indicator.
    stochastic = 16,

    // ── gerald appel ───────────────────────────────────────────────────────
    /// Identifies Gerald Appel's Moving Average Convergence Divergence (MACD) indicator.
    moving_average_convergence_divergence = 17,
    /// Identifies the Gerald Appel Percentage Price Oscillator (PPO) indicator.
    percentage_price_oscillator = 18,

    // ── igor livshin ───────────────────────────────────────────────────────
    /// Identifies the Igor Livshin Balance of Power (BOP) indicator.
    balance_of_power = 19,

    // ── jack hutson ────────────────────────────────────────────────────────
    /// Identifies Jack Hutson's Triple Exponential Moving Average Oscillator (TRIX) indicator.
    triple_exponential_moving_average_oscillator = 20,

    // ── john bollinger ─────────────────────────────────────────────────────
    /// Identifies the Bollinger Bands (BB) indicator.
    bollinger_bands = 21,
    /// Identifies John Bollinger's Bollinger Bands Trend (BBTrend) indicator.
    bollinger_bands_trend = 22,

    // ── john ehlers ────────────────────────────────────────────────────────
    /// Identifies the Ehlers Autocorrelation Indicator (ACI) heatmap, a bank of Pearson
    /// correlation coefficients between the current filtered series and a lagged copy
    /// of itself, following EasyLanguage listing 8-2.
    auto_correlation_indicator = 23,
    /// Identifies the Ehlers Autocorrelation Periodogram (ACP) heatmap, a discrete Fourier
    /// transform of the autocorrelation function over a configurable cycle-period range,
    /// following EasyLanguage listing 8-3.
    auto_correlation_periodogram = 24,
    /// Identifies the Ehlers Center of Gravity Oscillator (COG) indicator.
    center_of_gravity_oscillator = 25,
    /// Identifies the Ehlers Comb Band-Pass Spectrum (CBPS) heatmap indicator, a bank of
    /// 2-pole band-pass filters (one per cycle period) fed by a Butterworth highpass +
    /// Super Smoother pre-filter cascade, following EasyLanguage listing 10-1.
    comb_band_pass_spectrum = 26,
    /// Identifies the Ehlers Corona Signal To Noise Ratio (CSNR) heatmap indicator, exposing
    /// the intensity raster heatmap column and the current SNR mapped into the parameter range.
    corona_signal_to_noise_ratio = 27,
    /// Identifies the Ehlers Corona Spectrum (CSPECT) heatmap indicator, exposing the dB
    /// heatmap column, the weighted dominant cycle estimate and its 5-sample median.
    corona_spectrum = 28,
    /// Identifies the Ehlers Corona Swing Position (CSWING) heatmap indicator, exposing the
    /// intensity raster heatmap column and the current swing position mapped into the parameter range.
    corona_swing_position = 29,
    /// Identifies the Ehlers Corona Trend Vigor (CTV) heatmap indicator, exposing the intensity
    /// raster heatmap column and the current trend vigor scaled into the parameter range.
    corona_trend_vigor = 30,
    /// Identifies the Ehlers Cyber Cycle (CC) indicator.
    cyber_cycle = 31,
    /// Identifies the Ehlers Discrete Fourier Transform Spectrum (DFTPS) heatmap indicator,
    /// a mean-subtracted DFT power spectrum over a configurable cycle-period range.
    discrete_fourier_transform_spectrum = 32,
    /// Identifies the Ehlers Dominant Cycle (DC) indicator, exposing raw period, smoothed period and phase.
    dominant_cycle = 33,
    /// Identifies the Ehlers Fractal Adaptive Moving Average (FRAMA) indicator.
    fractal_adaptive_moving_average = 34,
    /// Identifies the Ehlers Hilbert Transformer Instantaneous Trend Line (HTITL) indicator,
    /// exposing trend value and dominant cycle period.
    hilbert_transformer_instantaneous_trend_line = 35,
    /// Identifies the Ehlers Instantaneous Trend Line (iTrend) indicator.
    instantaneous_trend_line = 36,
    /// Identifies the Ehlers MESA Adaptive Moving Average (MAMA) indicator.
    mesa_adaptive_moving_average = 37,
    /// Identifies the Ehlers Roofing Filter indicator.
    roofing_filter = 38,
    /// Identifies the Ehlers Sine Wave (SW) indicator, exposing sine value, lead sine,
    /// band, dominant cycle period and phase.
    sine_wave = 39,
    /// Identifies the Ehlers Super Smoother (SS) indicator.
    super_smoother = 40,
    /// Identifies the Ehlers Trend / Cycle Mode (TCM) indicator, exposing the trend/cycle
    /// value (+1 in trend, -1 in cycle), trend/cycle mode flags, instantaneous trend line,
    /// sine wave, lead sine wave, dominant cycle period and phase.
    trend_cycle_mode = 41,
    /// Identifies the Ehlers Zero-lag Error-Correcting Exponential Moving Average (ZECEMA) indicator.
    zero_lag_error_correcting_exponential_moving_average = 42,
    /// Identifies the Ehlers Zero-lag Exponential Moving Average (ZEMA) indicator.
    zero_lag_exponential_moving_average = 43,
    /// Identifies Ehlers' Transformed Discrete Fourier Transform Spectrum (TDFTS) indicator.
    transformed_discrete_fourier_transform_spectrum = 138,
    /// Identifies Ehlers' Autocorrelation Heatmap (ACH) indicator.
    auto_correlation_heatmap = 139,
    /// Identifies Ehlers' Roofed Autocorrelation Heatmap (RACH) indicator.
    roofed_auto_correlation_heatmap = 140,
    /// Identifies Ehlers' Filter Bank Spectrum (FBS) indicator.
    filter_bank_spectrum = 141,
    /// Identifies Ehlers' Griffiths Spectrum (GS) indicator.
    griffiths_spectrum = 142,
    /// Identifies Ehlers' Griffiths Dominant Cycle (GDC) indicator.
    griffiths_dominant_cycle = 143,
    /// Identifies Ehlers' Griffiths Predictor (GP) indicator.
    griffiths_predictor = 144,
    /// Identifies Ehlers' Band-Pass Indicator (BPI).
    band_pass_indicator = 145,
    /// Identifies Ehlers' Decycler (DCCL) indicator.
    decycler = 146,
    /// Identifies Ehlers' Decycler Oscillator (DCCLOSC) indicator.
    decycler_oscillator = 147,
    /// Identifies Ehlers' Hurst Coefficient (HURST) indicator.
    hurst_coefficient = 148,
    /// Identifies Ehlers' Empirical Mode Decomposition (EMD) indicator.
    empirical_mode_decomposition = 149,
    /// Identifies Ehlers' Deviation-Scaled Moving Average (DSMA) indicator.
    deviation_scaled_moving_average = 150,
    /// Identifies Ehlers' Deviation-Scaled Oscillator (DSOSC) indicator.
    deviation_scaled_oscillator = 151,
    /// Identifies Ehlers' Ultimate Smoother (ULSM) indicator.
    ultimate_smoother = 152,
    /// Identifies Ehlers' Ultimate Oscillator (ULOSC) indicator.
    ultimate_oscillator_ehlers = 153,
    /// Identifies Ehlers' Ultimate Bands (ULB) indicator.
    ultimate_bands = 154,
    /// Identifies Ehlers' Ultimate Channel (ULCH) indicator.
    ultimate_channel = 155,
    /// Identifies Ehlers' Ultimate Strength Index (ULSI) indicator.
    ultimate_strength_index = 156,
    /// Identifies Ehlers' Universal Oscillator (UNOSC) indicator.
    universal_oscillator = 157,
    /// Identifies Ehlers' Synthetic Oscillator (SYOSC) indicator.
    synthetic_oscillator = 158,
    /// Identifies Ehlers' Elegant Oscillator (ELOSC) indicator.
    elegant_oscillator = 159,
    /// Identifies Ehlers' Cybernetic Oscillator (CYOSC) indicator.
    cybernetic_oscillator = 160,
    /// Identifies Ehlers' Reflex (REFL) indicator.
    reflex = 161,
    /// Identifies Ehlers' Trendflex (TRFL) indicator.
    trendflex = 162,
    /// Identifies Ehlers' Projected Moving Average (PMA) indicator.
    projected_moving_average = 163,
    /// Identifies Ehlers' Laguerre Filter (LGFIL) indicator.
    laguerre_filter = 164,
    /// Identifies Ehlers' Laguerre Oscillator (LGOSC) indicator.
    laguerre_oscillator = 165,
    /// Identifies Ehlers' Moving Average Difference (MAD) indicator.
    moving_average_difference = 166,
    /// Identifies Ehlers' Moving Average Difference-Hann (MADH) indicator.
    moving_average_difference_hann = 167,
    /// Identifies Ehlers' Autocorrelation Reversals (ACR) indicator.
    auto_correlation_reversals = 168,
    /// Identifies Ehlers' Correlation Angle (CORA) indicator.
    correlation_angle = 169,
    /// Identifies Ehlers' Correlation Trend (CORT) indicator.
    correlation_trend = 170,
    /// Identifies Ehlers' Voss Predictive Filter (VOSS) indicator.
    voss_predictive_filter = 171,
    /// Identifies Ehlers' Recursive Median Filter (RMF) indicator.
    recursive_median_filter = 172,
    /// Identifies Ehlers' Median-Average Adaptive Filter (MAAF) indicator.
    median_average_adaptive_filter = 173,
    /// Identifies Ehlers' AutoTune Filter (AUTF) indicator.
    auto_tune_filter = 174,
    /// Identifies Ehlers' One Euro Filter (OEF) indicator.
    one_euro_filter = 175,
    /// Identifies Ehlers' Super Passband Filter (SPBF) indicator.
    super_passband_filter = 176,
    /// Identifies Ehlers' Truncated Bandpass Filter (TBPF) indicator.
    truncated_bandpass_filter = 177,
    /// Identifies Ehlers' Jack and Jill (JNJ) indicator.
    jack_and_jill = 178,
    /// Identifies Ehlers' Quotient Transform (QUOTR) indicator.
    quotient_transform = 179,
    /// Ehlers' Fourier Series Analysis (FSA).
    fourier_series_analysis = 180,
    /// Ehlers' AM Detector (AMD).
    am_detector = 181,
    /// Ehlers' FM Demodulator (FMD).
    fm_demodulator = 182,
    /// Ehlers' Reversion Index (REVI).
    reversion_index = 183,
    /// Ehlers' Relative Vigor Index (RVI).
    relative_vigor_index = 184,
    /// Ehlers' Continuation Index (CONI).
    continuation_index = 185,
    /// Ehlers' Even Better Sinewave (EBS).
    even_better_sinewave = 186,

    /// Identifies Ehlers' Hilbert Transformer Indicator (HTI).
    hilbert_transformer_indicator = 187,

    /// Identifies Ehlers' MESA Stochastic (MESTO) indicator.
    mesa_stochastic = 188,
    swiss_army_knife = 189,
    /// Ehlers' Fisher Adaptive Relative Strength Index (FARSI).
    fisher_adaptive_relative_strength_index = 190,
    /// Identifies Ehlers' Fisher Deviation-Scaled Oscillator (FDSO).
    fisher_deviation_scaled_oscillator = 191,
    /// Identifies Ehlers' Inverse Fisher Adaptive Stochastic (IFAST).
    inverse_fisher_adaptive_stochastic = 192,

    /// Identifies Ehlers' Inverse Fisher Cyber Cycle (IFCC).
    inverse_fisher_cyber_cycle = 193,

    /// Identifies Ehlers' Directional Movement Hann (DMH).
    directional_movement_hann = 194,
    rsi_hann = 195,
    /// Ehlers' RSI with Noise Elimination Technology (RSIN).
    rsi_net = 196,
    // Ehlers' Rocket RSI (RORSI).
    rocket_rsi = 197,
    // Ehlers' My RSI (MYRSI).
    my_rsi = 198,
    // Ehlers' Modified Relative Strength Index (MODRSI).
    modified_relative_strength_index = 199,
    /// Identifies Ehlers' Adaptive Relative Strength Index (ADARSI).
    adaptive_relative_strength_index = 200,

    /// Ehlers' Adaptive SuperSmoother (ADASUS).
    adaptive_super_smoother = 201,

    /// Ehlers' Adaptive Stochastic (ADASTO).
    adaptive_stochastic = 202,

    /// Ehlers’ Adaptive Band-Pass Indicator (ADABPI).
    adaptive_band_pass_indicator = 203,

    /// Ehlers' Adaptive Commodity Channel Index (ADACCI).
    adaptive_commodity_channel_index = 204,

    /// Ehlers' Swami Commodity Channel Index (SWACCI).
    swami_commodity_channel_index = 205,

    /// Ehlers' Swami Relative Strength Index (SWARSI).
    swami_relative_strength_index = 206,

    /// Ehlers' Swami Stochastic (SWASTO).
    swami_stochastic = 207,

    /// Ehlers' Swami Aroon (SWAARO).
    swami_aroon = 208,

    /// Ehlers' Swami Convolution (SWACON).
    swami_convolution = 209,

    /// Identifies Ehlers' Swami Market Mode (SWAMAM).
    swami_market_mode = 210,

    /// Ehlers' Swami Swing Wave (SWASW).
    swami_swing_wave = 211,
    /// Identifies Ehlers' Reverse EMA (REEMA).
    reverse_ema = 212,

    // ── joseph granville ───────────────────────────────────────────────────
    /// Identifies the Joseph Granville On-Balance Volume (OBV) indicator.
    on_balance_volume = 44,

    // ── larry williams ─────────────────────────────────────────────────────
    /// Identifies the Larry Williams Ultimate Oscillator (ULTOSC) indicator.
    ultimate_oscillator = 45,
    /// Identifies the Larry Williams Williams %R (WILL%R) indicator.
    williams_percent_r = 46,


    // ── lars von thienen ──
    bartels_periodicity_score = 120,
    complete_cycle_scanner = 121,
    composite_cycle = 122,
    cycle_phase_score = 123,
    cycle_polarity = 124,
    cycle_strength = 125,
    cycle_swing_momentum = 126,
    cyclic_smoothed_relative_strength_index = 127,
    detrended_rhythm_oscillators = 128,
    dominant_market_vibration = 129,
    dynamic_cycle_explorer = 130,
    goertzel_cycle_spectrum = 131,
    hodrick_prescott_smoothing_and_detrending = 132,
    metonic_relative_strength_index = 133,
    metonic_sentiment_index = 134,
    metonic_williams_percent_r = 135,
    phasing_oscillator = 136,
    lars_von_thienen_zero_lag_exponential_moving_average = 137,


    // ── manfred durschner ──────────────────────────────────────────────────
    /// Identifies the New Moving Average (NMA) indicator by Durschner.
    new_moving_average = 47,

    // ── marc chaikin ───────────────────────────────────────────────────────
    /// Identifies the Marc Chaikin Advance-Decline (A/D) indicator.
    advance_decline = 48,
    /// Identifies the Marc Chaikin Advance-Decline Oscillator (ADOSC) indicator.
    advance_decline_oscillator = 49,

    // ── mark jurik ─────────────────────────────────────────────────────────
    /// Identifies the Jurik Adaptive Relative Trend Strength Index (JARSX) indicator.
    jurik_adaptive_relative_trend_strength_index = 50,
    /// Identifies the Jurik Adaptive Zero Lag Velocity (JAVEL) indicator.
    jurik_adaptive_zero_lag_velocity = 51,
    /// Identifies the Jurik Commodity Channel Index (JCCX) indicator.
    jurik_commodity_channel_index = 52,
    /// Identifies the Jurik Composite Fractal Behavior Index (CFB) indicator.
    jurik_composite_fractal_behavior_index = 53,
    /// Identifies the Jurik Directional Movement Index (DMX) indicator.
    jurik_directional_movement_index = 54,
    /// Identifies the Jurik Fractal Adaptive Zero Lag Velocity (JVELCFB) indicator.
    jurik_fractal_adaptive_zero_lag_velocity = 55,
    /// Identifies the Jurik Moving Average (JMA) indicator.
    jurik_moving_average = 56,
    /// Identifies the Jurik Relative Trend Strength Index (RSX) indicator.
    jurik_relative_trend_strength_index = 57,
    /// Identifies the Jurik Turning Point Oscillator (JTPO) indicator.
    jurik_turning_point_oscillator = 58,
    /// Identifies the Jurik Wavelet Sampler (WAV) indicator.
    jurik_wavelet_sampler = 59,
    /// Identifies the Jurik Zero Lag Velocity (VEL) indicator.
    jurik_zero_lag_velocity = 60,

    // ── patrick mulloy ─────────────────────────────────────────────────────
    /// Identifies the Double Exponential Moving Average (DEMA) indicator.
    double_exponential_moving_average = 61,
    /// Identifies the Triple Exponential Moving Average (TEMA) indicator.
    triple_exponential_moving_average = 62,

    // ── perry kaufman ──────────────────────────────────────────────────────
    /// Identifies the Kaufman Adaptive Moving Average (KAMA) indicator.
    kaufman_adaptive_moving_average = 63,

    // ── tim tillson ────────────────────────────────────────────────────────
    /// Identifies the T2 Exponential Moving Average (T2EMA) indicator.
    t2_exponential_moving_average = 64,
    /// Identifies the T3 Exponential Moving Average (T3EMA) indicator.
    t3_exponential_moving_average = 65,

    // ── tushar chande ──────────────────────────────────────────────────────
    /// Identifies the Tushar Chande Aroon (AROON) indicator.
    aroon = 66,
    /// Identifies the Chande Momentum Oscillator (CMO) indicator.
    chande_momentum_oscillator = 67,
    /// Identifies the Tushar Chande Stochastic RSI (STOCHRSI) indicator.
    stochastic_relative_strength_index = 68,

    // ── vladimir kravchuk ──────────────────────────────────────────────────
    /// Identifies Vladimir Kravchuk's Adaptive Trend and Cycle Filter (ATCF) suite: a bank
    /// of five FIR filters (FATL, SATL, RFTL, RSTL, RBCI) plus three composites (FTLM, STLM, PCCI).
    adaptive_trend_and_cycle_filter = 69,

    // ── welles wilder ──────────────────────────────────────────────────────
    /// Identifies the Welles Wilder Average Directional Movement Index (ADX) indicator.
    average_directional_movement_index = 70,
    /// Identifies the Welles Wilder Average Directional Movement Index Rating (ADXR) indicator.
    average_directional_movement_index_rating = 71,
    /// Identifies the Welles Wilder Average True Range (ATR) indicator.
    average_true_range = 72,
    /// Identifies the Welles Wilder Directional Indicator Minus (-DI) indicator.
    directional_indicator_minus = 73,
    /// Identifies the Welles Wilder Directional Indicator Plus (+DI) indicator.
    directional_indicator_plus = 74,
    /// Identifies the Welles Wilder Directional Movement Index (DX) indicator.
    directional_movement_index = 75,
    /// Identifies the Welles Wilder Directional Movement Minus (-DM) indicator.
    directional_movement_minus = 76,
    /// Identifies the Welles Wilder Directional Movement Plus (+DM) indicator.
    directional_movement_plus = 77,
    /// Identifies the Welles Wilder Normalized Average True Range (NATR) indicator.
    normalized_average_true_range = 78,
    /// Identifies the Welles Wilder Parabolic Stop And Reverse (SAR) indicator.
    parabolic_stop_and_reverse = 79,
    /// Identifies the Relative Strength Index (RSI) indicator.
    relative_strength_index = 80,
    /// Identifies the Welles Wilder True Range (TR) indicator.
    true_range = 81,

    // ── custom ────────────────────────────────────────────────────────────
    /// Identifies the Goertzel power spectrum (GOERTZEL) indicator.
    goertzel_spectrum = 82,
    /// Identifies the Maximum Entropy Spectrum (MESPECT) heatmap indicator, a Burg
    /// maximum-entropy auto-regressive power spectrum over a configurable cycle-period range.
    maximum_entropy_spectrum = 83,

    // ── jean-philippe poton ───────────────────────────────────────────────
    /// Identifies the Fractal Dimension Index (FDI) indicator.
    fractal_dimension_index = 84,
    /// Identifies the Fractal Graph Dimension Index (FGDI) indicator.
    fractal_graph_dimension_index = 85,
    /// Identifies the Fractal Adaptive Simple Moving Average (FRASMA) indicator.
    fractal_adaptive_simple_moving_average = 86,
    /// Identifies the Fractal Adaptive Simple Moving Average 2 (FRASMA2) indicator.
    fractal_adaptive_simple_moving_average_2 = 87,
    /// Identifies the RS Fractal Adaptive Simple Moving Average (RSFRASMA) indicator.
    rescaled_fractal_adaptive_simple_moving_average = 88,
    /// Identifies the Fractal Bands (FBAN) indicator.
    fractal_bands = 89,
    /// Identifies the Fractal Bands Hybride Adaptive (FBANHA) indicator.
    fractal_bands_hybride_adaptive = 90,
    /// Identifies the Fractional Bands (FCTBAN) indicator.
    fractional_bands = 91,
    /// Identifies the Hurst Difference (HURDIF) indicator.
    hurst_difference = 92,

    // ── doug schaff ───────────────────────────────────────────────────────
    /// Identifies the Doug Schaff Schaff Trend Cycle (STC) indicator.
    schaff_trend_cycle = 93,

    // ── don mak ───────────────────────────────────────────────────────────
    /// Identifies the Don Mak Adaptive Exponential Moving Average (AEMA) indicator.
    adaptive_exponential_moving_average = 94,
    /// Identifies the Don Mak Instantaneous Sine Wave Period (ISWP) indicator.
    instantaneous_sine_wave_period = 95,
    /// Identifies the Don Mak Polynomial Fit Derivative (PFD) indicator.
    polynomial_fit_derivative = 96,
    /// Identifies the Don Mak Mexican Hat Wavelet (MHW) indicator.
    mexican_hat_wavelet = 97,
    /// Identifies the Don Mak Sinc Wavelet Band-Pass (SWB) indicator.
    sinc_wavelet_bandpass = 98,
    /// Identifies the Don Mak Modified Exponential Moving Average (MEMA) indicator.
    modified_exponential_moving_average = 99,
    /// Identifies the Don Mak Velocity-Corrected Exponential Moving Average (VCEMA) indicator.
    velocity_corrected_exponential_moving_average = 100,
    /// Identifies the Don Mak Polynomial Forecast (POF) indicator.
    polynomial_forecast = 101,
    /// Identifies the Don Mak Parabolic Vertex (PVTX) indicator.
    parabolic_vertex = 102,
    /// Identifies the Don Mak Cubic Vertex (CVTX) indicator.
    cubic_vertex = 103,
    /// Identifies the Raymond Lee Quantum Price Levels (QPL) indicator.
    quantum_price_levels = 104,
    /// Identifies the Zurab Silagadze Moving Mini-Max (MMM) indicator.
    moving_mini_max = 105,
    /// Identifies the William Blau True Strength Index (TSI) indicator.
    true_strength_index = 106,
    /// Identifies the William Blau Ergodic Oscillator (ERGODIC) indicator.
    ergodic_oscillator = 107,
    /// Identifies the William Blau Mean Deviation Index (MDI) indicator.
    mean_deviation_index = 108,
    /// Identifies the William Blau MACD Index (MACDI) indicator.
    macd_index = 109,
    /// Identifies the William Blau Double-Smoothed Momenta (DM) indicator.
    double_smoothed_momenta = 110,
    /// Identifies the William Blau Candlestick Momentum Index (CMI) indicator.
    candlestick_momentum_index = 111,
    /// Identifies the William Blau Candlestick Strength Index (CSI) indicator.
    candlestick_strength_index = 112,
    /// Identifies the William Blau Stochastic Momentum Index (SMI) indicator.
    stochastic_momentum_index = 113,
    /// Identifies the William Blau Double Smoothed Stochastic (DSS) indicator.
    double_smoothed_stochastic = 114,
    /// Identifies the William Blau Directional Trend Index (DTI) indicator.
    directional_trend_index = 115,
    /// Identifies the William Blau Tick Volume Indicator (TVI) indicator.
    tick_volume_indicator = 116,
    /// Identifies the William Blau Slope Divergence TSI Filter (SDTSI) indicator.
    slope_divergence_tsi_filter = 117,
    /// Identifies the William Blau ADX-Type Filter (ATF) indicator.
    adx_type_filter = 118,
    /// Identifies the William Blau Nonambiguous Trend Filter (NTF) indicator.
    nonambiguous_trend_filter = 119,

    /// Returns the camelCase string representation matching Go's String().

    pub fn asStr(self: Identifier) []const u8 {
        return switch (self) {
            .bartels_periodicity_score => "bartelsPeriodicityScore",
            .complete_cycle_scanner => "completeCycleScanner",
            .composite_cycle => "compositeCycle",
            .cycle_phase_score => "cyclePhaseScore",
            .cycle_polarity => "cyclePolarity",
            .cycle_strength => "cycleStrength",
            .cycle_swing_momentum => "cycleSwingMomentum",
            .cyclic_smoothed_relative_strength_index => "cyclicSmoothedRelativeStrengthIndex",
            .detrended_rhythm_oscillators => "detrendedRhythmOscillators",
            .dominant_market_vibration => "dominantMarketVibration",
            .dynamic_cycle_explorer => "dynamicCycleExplorer",
            .goertzel_cycle_spectrum => "goertzelCycleSpectrum",
            .hodrick_prescott_smoothing_and_detrending => "hodrickPrescottSmoothingAndDetrending",
            .metonic_relative_strength_index => "metonicRelativeStrengthIndex",
            .metonic_sentiment_index => "metonicSentimentIndex",
            .metonic_williams_percent_r => "metonicWilliamsPercentR",
            .phasing_oscillator => "phasingOscillator",
            .lars_von_thienen_zero_lag_exponential_moving_average => "larsVonThienenZeroLagExponentialMovingAverage",


            // ── common ────────────────────────────────────────────────────────────
            .absolute_price_oscillator => "absolutePriceOscillator",
            .exponential_moving_average => "exponentialMovingAverage",
            .linear_regression => "linearRegression",
            .momentum => "momentum",
            .pearsons_correlation_coefficient => "pearsonsCorrelationCoefficient",
            .rate_of_change => "rateOfChange",
            .rate_of_change_percent => "rateOfChangePercent",
            .rate_of_change_ratio => "rateOfChangeRatio",
            .simple_moving_average => "simpleMovingAverage",
            .standard_deviation => "standardDeviation",
            .triangular_moving_average => "triangularMovingAverage",
            .variance => "variance",
            .weighted_moving_average => "weightedMovingAverage",

            // ── arnaud legoux ──────────────────────────────────────────────────────
            .arnaud_legoux_moving_average => "arnaudLegouxMovingAverage",

            // ── donald lambert ─────────────────────────────────────────────────────
            .commodity_channel_index => "commodityChannelIndex",

            // ── gene quong ─────────────────────────────────────────────────────────
            .money_flow_index => "moneyFlowIndex",

            // ── george lane ────────────────────────────────────────────────────────
            .stochastic => "stochastic",

            // ── gerald appel ───────────────────────────────────────────────────────
            .moving_average_convergence_divergence => "movingAverageConvergenceDivergence",
            .percentage_price_oscillator => "percentagePriceOscillator",

            // ── igor livshin ───────────────────────────────────────────────────────
            .balance_of_power => "balanceOfPower",

            // ── jack hutson ────────────────────────────────────────────────────────
            .triple_exponential_moving_average_oscillator => "tripleExponentialMovingAverageOscillator",

            // ── john bollinger ─────────────────────────────────────────────────────
            .bollinger_bands => "bollingerBands",
            .bollinger_bands_trend => "bollingerBandsTrend",

            // ── john ehlers ────────────────────────────────────────────────────────
            .auto_correlation_indicator => "autoCorrelationIndicator",
            .auto_correlation_periodogram => "autoCorrelationPeriodogram",
            .center_of_gravity_oscillator => "centerOfGravityOscillator",
            .comb_band_pass_spectrum => "combBandPassSpectrum",
            .corona_signal_to_noise_ratio => "coronaSignalToNoiseRatio",
            .corona_spectrum => "coronaSpectrum",
            .corona_swing_position => "coronaSwingPosition",
            .corona_trend_vigor => "coronaTrendVigor",
            .cyber_cycle => "cyberCycle",
            .discrete_fourier_transform_spectrum => "discreteFourierTransformSpectrum",
            .dominant_cycle => "dominantCycle",
            .fractal_adaptive_moving_average => "fractalAdaptiveMovingAverage",
            .hilbert_transformer_instantaneous_trend_line => "hilbertTransformerInstantaneousTrendLine",
            .instantaneous_trend_line => "instantaneousTrendLine",
            .mesa_adaptive_moving_average => "mesaAdaptiveMovingAverage",
            .roofing_filter => "roofingFilter",
            .sine_wave => "sineWave",
            .super_smoother => "superSmoother",
            .trend_cycle_mode => "trendCycleMode",
            .zero_lag_error_correcting_exponential_moving_average => "zeroLagErrorCorrectingExponentialMovingAverage",
            .zero_lag_exponential_moving_average => "zeroLagExponentialMovingAverage",
            .transformed_discrete_fourier_transform_spectrum => "transformedDiscreteFourierTransformSpectrum",
            .auto_correlation_heatmap => "autoCorrelationHeatmap",
            .roofed_auto_correlation_heatmap => "roofedAutoCorrelationHeatmap",
            .filter_bank_spectrum => "filterBankSpectrum",
            .griffiths_spectrum => "griffithsSpectrum",
            .griffiths_dominant_cycle => "griffithsDominantCycle",
            .griffiths_predictor => "griffithsPredictor",
            .band_pass_indicator => "bandPassIndicator",
            .decycler => "decycler",
            .decycler_oscillator => "decyclerOscillator",
            .hurst_coefficient => "hurstCoefficient",
            .empirical_mode_decomposition => "empiricalModeDecomposition",
            .deviation_scaled_moving_average => "deviationScaledMovingAverage",
            .deviation_scaled_oscillator => "deviationScaledOscillator",
            .ultimate_smoother => "ultimateSmoother",
            .ultimate_oscillator_ehlers => "ultimateOscillatorEhlers",
            .ultimate_bands => "ultimateBands",
            .ultimate_channel => "ultimateChannel",
            .ultimate_strength_index => "ultimateStrengthIndex",
            .universal_oscillator => "universalOscillator",
            .synthetic_oscillator => "syntheticOscillator",
            .elegant_oscillator => "elegantOscillator",
            .cybernetic_oscillator => "cyberneticOscillator",
            .reflex => "reflex",
            .trendflex => "trendflex",
            .projected_moving_average => "projectedMovingAverage",
            .laguerre_filter => "laguerreFilter",
            .laguerre_oscillator => "laguerreOscillator",
            .moving_average_difference => "movingAverageDifference",
            .moving_average_difference_hann => "movingAverageDifferenceHann",
            .auto_correlation_reversals => "autoCorrelationReversals",
            .correlation_angle => "correlationAngle",
            .correlation_trend => "correlationTrend",
            .voss_predictive_filter => "vossPredictiveFilter",
            .recursive_median_filter => "recursiveMedianFilter",
            .median_average_adaptive_filter => "medianAverageAdaptiveFilter",
            .auto_tune_filter => "autoTuneFilter",
            .one_euro_filter => "oneEuroFilter",
            .super_passband_filter => "superPassbandFilter",
            .truncated_bandpass_filter => "truncatedBandpassFilter",
            .jack_and_jill => "jackAndJill",
            .quotient_transform => "quotientTransform",
            .fourier_series_analysis => "fourierSeriesAnalysis",
            .am_detector => "amDetector",
            .fm_demodulator => "fmDemodulator",
            .reversion_index => "reversionIndex",
            .relative_vigor_index => "relativeVigorIndex",
            .continuation_index => "continuationIndex",
            .even_better_sinewave => "evenBetterSinewave",
            .hilbert_transformer_indicator => "hilbertTransformerIndicator",
            .mesa_stochastic => "mesaStochastic",
            .swiss_army_knife => "swissArmyKnife",
            .fisher_adaptive_relative_strength_index => "fisherAdaptiveRelativeStrengthIndex",
            .fisher_deviation_scaled_oscillator => "fisherDeviationScaledOscillator",
            .inverse_fisher_adaptive_stochastic => "inverseFisherAdaptiveStochastic",
            .inverse_fisher_cyber_cycle => "inverseFisherCyberCycle",
            .directional_movement_hann => "directionalMovementHann",
            .rsi_hann => "rsiHann",
            .rsi_net => "rsiNet",
            .rocket_rsi => "rocketRsi",
            .my_rsi => "myRsi",
            .modified_relative_strength_index => "modifiedRelativeStrengthIndex",
            .adaptive_relative_strength_index => "adaptiveRelativeStrengthIndex",
            .adaptive_super_smoother => "adaptiveSuperSmoother",
            .adaptive_stochastic => "adaptiveStochastic",
            .adaptive_band_pass_indicator => "adaptiveBandPassIndicator",
            .adaptive_commodity_channel_index => "adaptiveCommodityChannelIndex",
            .swami_commodity_channel_index => "swamiCommodityChannelIndex",
            .swami_relative_strength_index => "swamiRelativeStrengthIndex",
            .swami_stochastic => "swamiStochastic",
            .swami_aroon => "swamiAroon",
            .swami_convolution => "swamiConvolution",
            .swami_market_mode => "swamiMarketMode",
            .swami_swing_wave => "swamiSwingWave",
            .reverse_ema => "reverseEma",

            // ── joseph granville ───────────────────────────────────────────────────
            .on_balance_volume => "onBalanceVolume",

            // ── larry williams ─────────────────────────────────────────────────────
            .ultimate_oscillator => "ultimateOscillator",
            .williams_percent_r => "williamsPercentR",

            // ── manfred durschner ──────────────────────────────────────────────────
            .new_moving_average => "newMovingAverage",

            // ── marc chaikin ───────────────────────────────────────────────────────
            .advance_decline => "advanceDecline",
            .advance_decline_oscillator => "advanceDeclineOscillator",

            // ── mark jurik ─────────────────────────────────────────────────────────
            .jurik_adaptive_relative_trend_strength_index => "jurikAdaptiveRelativeTrendStrengthIndex",
            .jurik_adaptive_zero_lag_velocity => "jurikAdaptiveZeroLagVelocity",
            .jurik_commodity_channel_index => "jurikCommodityChannelIndex",
            .jurik_composite_fractal_behavior_index => "jurikCompositeFractalBehaviorIndex",
            .jurik_directional_movement_index => "jurikDirectionalMovementIndex",
            .jurik_fractal_adaptive_zero_lag_velocity => "jurikFractalAdaptiveZeroLagVelocity",
            .jurik_moving_average => "jurikMovingAverage",
            .jurik_relative_trend_strength_index => "jurikRelativeTrendStrengthIndex",
            .jurik_turning_point_oscillator => "jurikTurningPointOscillator",
            .jurik_wavelet_sampler => "jurikWaveletSampler",
            .jurik_zero_lag_velocity => "jurikZeroLagVelocity",

            // ── patrick mulloy ─────────────────────────────────────────────────────
            .double_exponential_moving_average => "doubleExponentialMovingAverage",
            .triple_exponential_moving_average => "tripleExponentialMovingAverage",

            // ── perry kaufman ──────────────────────────────────────────────────────
            .kaufman_adaptive_moving_average => "kaufmanAdaptiveMovingAverage",

            // ── tim tillson ────────────────────────────────────────────────────────
            .t2_exponential_moving_average => "t2ExponentialMovingAverage",
            .t3_exponential_moving_average => "t3ExponentialMovingAverage",

            // ── tushar chande ──────────────────────────────────────────────────────
            .aroon => "aroon",
            .chande_momentum_oscillator => "chandeMomentumOscillator",
            .stochastic_relative_strength_index => "stochasticRelativeStrengthIndex",

            // ── vladimir kravchuk ──────────────────────────────────────────────────
            .adaptive_trend_and_cycle_filter => "adaptiveTrendAndCycleFilter",

            // ── welles wilder ──────────────────────────────────────────────────────
            .average_directional_movement_index => "averageDirectionalMovementIndex",
            .average_directional_movement_index_rating => "averageDirectionalMovementIndexRating",
            .average_true_range => "averageTrueRange",
            .directional_indicator_minus => "directionalIndicatorMinus",
            .directional_indicator_plus => "directionalIndicatorPlus",
            .directional_movement_index => "directionalMovementIndex",
            .directional_movement_minus => "directionalMovementMinus",
            .directional_movement_plus => "directionalMovementPlus",
            .normalized_average_true_range => "normalizedAverageTrueRange",
            .parabolic_stop_and_reverse => "parabolicStopAndReverse",
            .relative_strength_index => "relativeStrengthIndex",
            .true_range => "trueRange",

            // ── custom ────────────────────────────────────────────────────────────
            .goertzel_spectrum => "goertzelSpectrum",
            .maximum_entropy_spectrum => "maximumEntropySpectrum",

            // ── jean-philippe poton ───────────────────────────────────────────────
            .fractal_dimension_index => "fractalDimensionIndex",
            .fractal_graph_dimension_index => "fractalGraphDimensionIndex",
            .fractal_adaptive_simple_moving_average => "fractalAdaptiveSimpleMovingAverage",
            .fractal_adaptive_simple_moving_average_2 => "fractalAdaptiveSimpleMovingAverage2",
            .rescaled_fractal_adaptive_simple_moving_average => "rescaledFractalAdaptiveSimpleMovingAverage",
            .fractal_bands => "fractalBands",
            .fractal_bands_hybride_adaptive => "fractalBandsHybrideAdaptive",
            .fractional_bands => "fractionalBands",
            .hurst_difference => "hurstDifference",
            .schaff_trend_cycle => "schaffTrendCycle",
            .adaptive_exponential_moving_average => "adaptiveExponentialMovingAverage",
            .instantaneous_sine_wave_period => "instantaneousSineWavePeriod",
            .polynomial_fit_derivative => "polynomialFitDerivative",
            .mexican_hat_wavelet => "mexicanHatWavelet",
            .sinc_wavelet_bandpass => "sincWaveletBandpass",
            .modified_exponential_moving_average => "modifiedExponentialMovingAverage",
            .velocity_corrected_exponential_moving_average => "velocityCorrectedExponentialMovingAverage",
            .polynomial_forecast => "polynomialForecast",
            .parabolic_vertex => "parabolicVertex",
            .cubic_vertex => "cubicVertex",
            .quantum_price_levels => "quantumPriceLevels",
            .moving_mini_max => "movingMiniMax",
            .true_strength_index => "trueStrengthIndex",
            .ergodic_oscillator => "ergodicOscillator",
            .mean_deviation_index => "meanDeviationIndex",
            .macd_index => "macdIndex",
            .double_smoothed_momenta => "doubleSmoothedMomenta",
            .candlestick_momentum_index => "candlestickMomentumIndex",
            .candlestick_strength_index => "candlestickStrengthIndex",
            .stochastic_momentum_index => "stochasticMomentumIndex",
            .double_smoothed_stochastic => "doubleSmoothedStochastic",
            .directional_trend_index => "directionalTrendIndex",
            .tick_volume_indicator => "tickVolumeIndicator",
            .slope_divergence_tsi_filter => "slopeDivergenceTsiFilter",
            .adx_type_filter => "adxTypeFilter",
            .nonambiguous_trend_filter => "nonambiguousTrendFilter",
        };
    }

    /// Parses a camelCase string into an Identifier.
    pub fn fromStr(s: []const u8) ?Identifier {
        const map = .{
            .{ "bartelsPeriodicityScore", Identifier.bartels_periodicity_score },
            .{ "completeCycleScanner", Identifier.complete_cycle_scanner },
            .{ "compositeCycle", Identifier.composite_cycle },
            .{ "cyclePhaseScore", Identifier.cycle_phase_score },
            .{ "cyclePolarity", Identifier.cycle_polarity },
            .{ "cycleStrength", Identifier.cycle_strength },
            .{ "cycleSwingMomentum", Identifier.cycle_swing_momentum },
            .{ "cyclicSmoothedRelativeStrengthIndex", Identifier.cyclic_smoothed_relative_strength_index },
            .{ "detrendedRhythmOscillators", Identifier.detrended_rhythm_oscillators },
            .{ "dominantMarketVibration", Identifier.dominant_market_vibration },
            .{ "dynamicCycleExplorer", Identifier.dynamic_cycle_explorer },
            .{ "goertzelCycleSpectrum", Identifier.goertzel_cycle_spectrum },
            .{ "hodrickPrescottSmoothingAndDetrending", Identifier.hodrick_prescott_smoothing_and_detrending },
            .{ "metonicRelativeStrengthIndex", Identifier.metonic_relative_strength_index },
            .{ "metonicSentimentIndex", Identifier.metonic_sentiment_index },
            .{ "metonicWilliamsPercentR", Identifier.metonic_williams_percent_r },
            .{ "phasingOscillator", Identifier.phasing_oscillator },
            .{ "larsVonThienenZeroLagExponentialMovingAverage", Identifier.lars_von_thienen_zero_lag_exponential_moving_average },


            // ── common ────────────────────────────────────────────────────────────
            .{ "absolutePriceOscillator", Identifier.absolute_price_oscillator },
            .{ "exponentialMovingAverage", Identifier.exponential_moving_average },
            .{ "linearRegression", Identifier.linear_regression },
            .{ "momentum", Identifier.momentum },
            .{ "pearsonsCorrelationCoefficient", Identifier.pearsons_correlation_coefficient },
            .{ "rateOfChange", Identifier.rate_of_change },
            .{ "rateOfChangePercent", Identifier.rate_of_change_percent },
            .{ "rateOfChangeRatio", Identifier.rate_of_change_ratio },
            .{ "simpleMovingAverage", Identifier.simple_moving_average },
            .{ "standardDeviation", Identifier.standard_deviation },
            .{ "triangularMovingAverage", Identifier.triangular_moving_average },
            .{ "variance", Identifier.variance },
            .{ "weightedMovingAverage", Identifier.weighted_moving_average },

            // ── arnaud legoux ──────────────────────────────────────────────────────
            .{ "arnaudLegouxMovingAverage", Identifier.arnaud_legoux_moving_average },

            // ── donald lambert ─────────────────────────────────────────────────────
            .{ "commodityChannelIndex", Identifier.commodity_channel_index },

            // ── gene quong ─────────────────────────────────────────────────────────
            .{ "moneyFlowIndex", Identifier.money_flow_index },

            // ── george lane ────────────────────────────────────────────────────────
            .{ "stochastic", Identifier.stochastic },

            // ── gerald appel ───────────────────────────────────────────────────────
            .{ "movingAverageConvergenceDivergence", Identifier.moving_average_convergence_divergence },
            .{ "percentagePriceOscillator", Identifier.percentage_price_oscillator },

            // ── igor livshin ───────────────────────────────────────────────────────
            .{ "balanceOfPower", Identifier.balance_of_power },

            // ── jack hutson ────────────────────────────────────────────────────────
            .{ "tripleExponentialMovingAverageOscillator", Identifier.triple_exponential_moving_average_oscillator },

            // ── john bollinger ─────────────────────────────────────────────────────
            .{ "bollingerBands", Identifier.bollinger_bands },
            .{ "bollingerBandsTrend", Identifier.bollinger_bands_trend },

            // ── john ehlers ────────────────────────────────────────────────────────
            .{ "autoCorrelationIndicator", Identifier.auto_correlation_indicator },
            .{ "autoCorrelationPeriodogram", Identifier.auto_correlation_periodogram },
            .{ "centerOfGravityOscillator", Identifier.center_of_gravity_oscillator },
            .{ "combBandPassSpectrum", Identifier.comb_band_pass_spectrum },
            .{ "coronaSignalToNoiseRatio", Identifier.corona_signal_to_noise_ratio },
            .{ "coronaSpectrum", Identifier.corona_spectrum },
            .{ "coronaSwingPosition", Identifier.corona_swing_position },
            .{ "coronaTrendVigor", Identifier.corona_trend_vigor },
            .{ "cyberCycle", Identifier.cyber_cycle },
            .{ "discreteFourierTransformSpectrum", Identifier.discrete_fourier_transform_spectrum },
            .{ "dominantCycle", Identifier.dominant_cycle },
            .{ "fractalAdaptiveMovingAverage", Identifier.fractal_adaptive_moving_average },
            .{ "hilbertTransformerInstantaneousTrendLine", Identifier.hilbert_transformer_instantaneous_trend_line },
            .{ "instantaneousTrendLine", Identifier.instantaneous_trend_line },
            .{ "mesaAdaptiveMovingAverage", Identifier.mesa_adaptive_moving_average },
            .{ "roofingFilter", Identifier.roofing_filter },
            .{ "sineWave", Identifier.sine_wave },
            .{ "superSmoother", Identifier.super_smoother },
            .{ "trendCycleMode", Identifier.trend_cycle_mode },
            .{ "zeroLagErrorCorrectingExponentialMovingAverage", Identifier.zero_lag_error_correcting_exponential_moving_average },
            .{ "zeroLagExponentialMovingAverage", Identifier.zero_lag_exponential_moving_average },
            .{ "transformedDiscreteFourierTransformSpectrum", Identifier.transformed_discrete_fourier_transform_spectrum },
            .{ "autoCorrelationHeatmap", Identifier.auto_correlation_heatmap },
            .{ "roofedAutoCorrelationHeatmap", Identifier.roofed_auto_correlation_heatmap },
            .{ "filterBankSpectrum", Identifier.filter_bank_spectrum },
            .{ "griffithsSpectrum", Identifier.griffiths_spectrum },
            .{ "griffithsDominantCycle", Identifier.griffiths_dominant_cycle },
            .{ "griffithsPredictor", Identifier.griffiths_predictor },
            .{ "bandPassIndicator", Identifier.band_pass_indicator },
            .{ "decycler", Identifier.decycler },
            .{ "decyclerOscillator", Identifier.decycler_oscillator },
            .{ "hurstCoefficient", Identifier.hurst_coefficient },
            .{ "empiricalModeDecomposition", Identifier.empirical_mode_decomposition },
            .{ "deviationScaledMovingAverage", Identifier.deviation_scaled_moving_average },
            .{ "deviationScaledOscillator", Identifier.deviation_scaled_oscillator },
            .{ "ultimateSmoother", Identifier.ultimate_smoother },
            .{ "ultimateOscillatorEhlers", Identifier.ultimate_oscillator_ehlers },
            .{ "ultimateBands", Identifier.ultimate_bands },
            .{ "ultimateChannel", Identifier.ultimate_channel },
            .{ "ultimateStrengthIndex", Identifier.ultimate_strength_index },
            .{ "universalOscillator", Identifier.universal_oscillator },
            .{ "syntheticOscillator", Identifier.synthetic_oscillator },
            .{ "elegantOscillator", Identifier.elegant_oscillator },
            .{ "cyberneticOscillator", Identifier.cybernetic_oscillator },
            .{ "reflex", Identifier.reflex },
            .{ "trendflex", Identifier.trendflex },
            .{ "projectedMovingAverage", Identifier.projected_moving_average },
            .{ "laguerreFilter", Identifier.laguerre_filter },
            .{ "laguerreOscillator", Identifier.laguerre_oscillator },
            .{ "movingAverageDifference", Identifier.moving_average_difference },
            .{ "movingAverageDifferenceHann", Identifier.moving_average_difference_hann },
            .{ "autoCorrelationReversals", Identifier.auto_correlation_reversals },
            .{ "correlationAngle", Identifier.correlation_angle },
            .{ "correlationTrend", Identifier.correlation_trend },
            .{ "vossPredictiveFilter", Identifier.voss_predictive_filter },
            .{ "recursiveMedianFilter", Identifier.recursive_median_filter },
            .{ "medianAverageAdaptiveFilter", Identifier.median_average_adaptive_filter },
            .{ "autoTuneFilter", Identifier.auto_tune_filter },
            .{ "oneEuroFilter", Identifier.one_euro_filter },
            .{ "superPassbandFilter", Identifier.super_passband_filter },
            .{ "truncatedBandpassFilter", Identifier.truncated_bandpass_filter },
            .{ "jackAndJill", Identifier.jack_and_jill },
            .{ "quotientTransform", Identifier.quotient_transform },
            .{ "fourierSeriesAnalysis", Identifier.fourier_series_analysis },
            .{ "amDetector", Identifier.am_detector },
            .{ "fmDemodulator", Identifier.fm_demodulator },
            .{ "reversionIndex", Identifier.reversion_index },
            .{ "relativeVigorIndex", Identifier.relative_vigor_index },
            .{ "continuationIndex", Identifier.continuation_index },
            .{ "evenBetterSinewave", Identifier.even_better_sinewave },
            .{ "hilbertTransformerIndicator", Identifier.hilbert_transformer_indicator },
            .{ "mesaStochastic", Identifier.mesa_stochastic },
            .{ "swissArmyKnife", Identifier.swiss_army_knife },
            .{ "fisherAdaptiveRelativeStrengthIndex", Identifier.fisher_adaptive_relative_strength_index },
            .{ "fisherDeviationScaledOscillator", Identifier.fisher_deviation_scaled_oscillator },
            .{ "inverseFisherAdaptiveStochastic", Identifier.inverse_fisher_adaptive_stochastic },
            .{ "inverseFisherCyberCycle", Identifier.inverse_fisher_cyber_cycle },
            .{ "directionalMovementHann", Identifier.directional_movement_hann },
            .{ "rsiHann", Identifier.rsi_hann },
            .{ "rsiNet", Identifier.rsi_net },
            .{ "rocketRsi", Identifier.rocket_rsi },
            .{ "myRsi", Identifier.my_rsi },
            .{ "modifiedRelativeStrengthIndex", Identifier.modified_relative_strength_index },
            .{ "adaptiveRelativeStrengthIndex", Identifier.adaptive_relative_strength_index },
            .{ "adaptiveSuperSmoother", Identifier.adaptive_super_smoother },
            .{ "adaptiveStochastic", Identifier.adaptive_stochastic },
            .{ "adaptiveBandPassIndicator", Identifier.adaptive_band_pass_indicator },
            .{ "adaptiveCommodityChannelIndex", Identifier.adaptive_commodity_channel_index },
            .{ "swamiCommodityChannelIndex", Identifier.swami_commodity_channel_index },
            .{ "swamiRelativeStrengthIndex", Identifier.swami_relative_strength_index },
            .{ "swamiStochastic", Identifier.swami_stochastic },
            .{ "swamiAroon", Identifier.swami_aroon },
            .{ "swamiConvolution", Identifier.swami_convolution },
            .{ "swamiMarketMode", Identifier.swami_market_mode },
            .{ "swamiSwingWave", Identifier.swami_swing_wave },
            .{ "reverseEma", Identifier.reverse_ema },

            // ── joseph granville ───────────────────────────────────────────────────
            .{ "onBalanceVolume", Identifier.on_balance_volume },

            // ── larry williams ─────────────────────────────────────────────────────
            .{ "ultimateOscillator", Identifier.ultimate_oscillator },
            .{ "williamsPercentR", Identifier.williams_percent_r },

            // ── manfred durschner ──────────────────────────────────────────────────
            .{ "newMovingAverage", Identifier.new_moving_average },

            // ── marc chaikin ───────────────────────────────────────────────────────
            .{ "advanceDecline", Identifier.advance_decline },
            .{ "advanceDeclineOscillator", Identifier.advance_decline_oscillator },

            // ── mark jurik ─────────────────────────────────────────────────────────
            .{ "jurikAdaptiveRelativeTrendStrengthIndex", Identifier.jurik_adaptive_relative_trend_strength_index },
            .{ "jurikAdaptiveZeroLagVelocity", Identifier.jurik_adaptive_zero_lag_velocity },
            .{ "jurikCommodityChannelIndex", Identifier.jurik_commodity_channel_index },
            .{ "jurikCompositeFractalBehaviorIndex", Identifier.jurik_composite_fractal_behavior_index },
            .{ "jurikDirectionalMovementIndex", Identifier.jurik_directional_movement_index },
            .{ "jurikFractalAdaptiveZeroLagVelocity", Identifier.jurik_fractal_adaptive_zero_lag_velocity },
            .{ "jurikMovingAverage", Identifier.jurik_moving_average },
            .{ "jurikRelativeTrendStrengthIndex", Identifier.jurik_relative_trend_strength_index },
            .{ "jurikTurningPointOscillator", Identifier.jurik_turning_point_oscillator },
            .{ "jurikWaveletSampler", Identifier.jurik_wavelet_sampler },
            .{ "jurikZeroLagVelocity", Identifier.jurik_zero_lag_velocity },

            // ── patrick mulloy ─────────────────────────────────────────────────────
            .{ "doubleExponentialMovingAverage", Identifier.double_exponential_moving_average },
            .{ "tripleExponentialMovingAverage", Identifier.triple_exponential_moving_average },

            // ── perry kaufman ──────────────────────────────────────────────────────
            .{ "kaufmanAdaptiveMovingAverage", Identifier.kaufman_adaptive_moving_average },

            // ── tim tillson ────────────────────────────────────────────────────────
            .{ "t2ExponentialMovingAverage", Identifier.t2_exponential_moving_average },
            .{ "t3ExponentialMovingAverage", Identifier.t3_exponential_moving_average },

            // ── tushar chande ──────────────────────────────────────────────────────
            .{ "aroon", Identifier.aroon },
            .{ "chandeMomentumOscillator", Identifier.chande_momentum_oscillator },
            .{ "stochasticRelativeStrengthIndex", Identifier.stochastic_relative_strength_index },

            // ── vladimir kravchuk ──────────────────────────────────────────────────
            .{ "adaptiveTrendAndCycleFilter", Identifier.adaptive_trend_and_cycle_filter },

            // ── welles wilder ──────────────────────────────────────────────────────
            .{ "averageDirectionalMovementIndex", Identifier.average_directional_movement_index },
            .{ "averageDirectionalMovementIndexRating", Identifier.average_directional_movement_index_rating },
            .{ "averageTrueRange", Identifier.average_true_range },
            .{ "directionalIndicatorMinus", Identifier.directional_indicator_minus },
            .{ "directionalIndicatorPlus", Identifier.directional_indicator_plus },
            .{ "directionalMovementIndex", Identifier.directional_movement_index },
            .{ "directionalMovementMinus", Identifier.directional_movement_minus },
            .{ "directionalMovementPlus", Identifier.directional_movement_plus },
            .{ "normalizedAverageTrueRange", Identifier.normalized_average_true_range },
            .{ "parabolicStopAndReverse", Identifier.parabolic_stop_and_reverse },
            .{ "relativeStrengthIndex", Identifier.relative_strength_index },
            .{ "trueRange", Identifier.true_range },

            // ── custom ────────────────────────────────────────────────────────────
            .{ "goertzelSpectrum", Identifier.goertzel_spectrum },
            .{ "maximumEntropySpectrum", Identifier.maximum_entropy_spectrum },

            // ── jean-philippe poton ───────────────────────────────────────────────
            .{ "fractalDimensionIndex", Identifier.fractal_dimension_index },
            .{ "fractalGraphDimensionIndex", Identifier.fractal_graph_dimension_index },
            .{ "fractalAdaptiveSimpleMovingAverage", Identifier.fractal_adaptive_simple_moving_average },
            .{ "fractalAdaptiveSimpleMovingAverage2", Identifier.fractal_adaptive_simple_moving_average_2 },
            .{ "rescaledFractalAdaptiveSimpleMovingAverage", Identifier.rescaled_fractal_adaptive_simple_moving_average },
            .{ "fractalBands", Identifier.fractal_bands },
            .{ "fractalBandsHybrideAdaptive", Identifier.fractal_bands_hybride_adaptive },
            .{ "fractionalBands", Identifier.fractional_bands },
            .{ "hurstDifference", Identifier.hurst_difference },
            .{ "schaffTrendCycle", Identifier.schaff_trend_cycle },
            .{ "adaptiveExponentialMovingAverage", Identifier.adaptive_exponential_moving_average },
            .{ "instantaneousSineWavePeriod", Identifier.instantaneous_sine_wave_period },
            .{ "polynomialFitDerivative", Identifier.polynomial_fit_derivative },
            .{ "mexicanHatWavelet", Identifier.mexican_hat_wavelet },
            .{ "sincWaveletBandpass", Identifier.sinc_wavelet_bandpass },
            .{ "modifiedExponentialMovingAverage", Identifier.modified_exponential_moving_average },
            .{ "velocityCorrectedExponentialMovingAverage", Identifier.velocity_corrected_exponential_moving_average },
            .{ "polynomialForecast", Identifier.polynomial_forecast },
            .{ "parabolicVertex", Identifier.parabolic_vertex },
            .{ "cubicVertex", Identifier.cubic_vertex },
            .{ "quantumPriceLevels", Identifier.quantum_price_levels },
            .{ "movingMiniMax", Identifier.moving_mini_max },
            .{ "trueStrengthIndex", Identifier.true_strength_index },
            .{ "ergodicOscillator", Identifier.ergodic_oscillator },
            .{ "meanDeviationIndex", Identifier.mean_deviation_index },
            .{ "macdIndex", Identifier.macd_index },
            .{ "doubleSmoothedMomenta", Identifier.double_smoothed_momenta },
            .{ "candlestickMomentumIndex", Identifier.candlestick_momentum_index },
            .{ "candlestickStrengthIndex", Identifier.candlestick_strength_index },
            .{ "stochasticMomentumIndex", Identifier.stochastic_momentum_index },
            .{ "doubleSmoothedStochastic", Identifier.double_smoothed_stochastic },
            .{ "directionalTrendIndex", Identifier.directional_trend_index },
            .{ "tickVolumeIndicator", Identifier.tick_volume_indicator },
            .{ "slopeDivergenceTsiFilter", Identifier.slope_divergence_tsi_filter },
            .{ "adxTypeFilter", Identifier.adx_type_filter },
            .{ "nonambiguousTrendFilter", Identifier.nonambiguous_trend_filter },
        };

        inline for (map) |entry| {
            if (std.mem.eql(u8, s, entry[0])) return entry[1];
        }
        return null;
    }
};

const std = @import("std");
const testing = std.testing;

test "identifier asStr round-trip" {
    // Test a few representative identifiers.
    try testing.expectEqualStrings("simpleMovingAverage", Identifier.simple_moving_average.asStr());
    try testing.expectEqualStrings("bollingerBands", Identifier.bollinger_bands.asStr());
    try testing.expectEqualStrings("autoCorrelationPeriodogram", Identifier.auto_correlation_periodogram.asStr());
}

test "identifier fromStr round-trip" {
    try testing.expectEqual(Identifier.simple_moving_average, Identifier.fromStr("simpleMovingAverage").?);
    try testing.expectEqual(Identifier.bollinger_bands, Identifier.fromStr("bollingerBands").?);
    try testing.expectEqual(@as(?Identifier, null), Identifier.fromStr("nonExistent"));
}

test "identifier fromStr all variants" {
    // Verify every variant round-trips through asStr/fromStr.
    for (std.meta.tags(Identifier)) |id| {
        const str = id.asStr();
        const parsed = Identifier.fromStr(str);
        try testing.expectEqual(id, parsed.?);
    }
}
