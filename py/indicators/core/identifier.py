"""Enumerates all implemented indicators."""

from enum import IntEnum


class Identifier(IntEnum):
    """Identifies an indicator by enumerating all implemented indicators."""

    # ── common ────────────────────────────────────────────────────────────

    # Identifies the Absolute Price Oscillator (APO) indicator.
    ABSOLUTE_PRICE_OSCILLATOR = 0

    # Identifies the Exponential Moving Average (EMA) indicator.
    EXPONENTIAL_MOVING_AVERAGE = 1

    # Identifies the Linear Regression (LINEARREG) indicator.
    LINEAR_REGRESSION = 2

    # Identifies the Momentum (MOM) indicator.
    MOMENTUM = 3

    # Identifies the Pearson's Correlation Coefficient (CORREL) indicator.
    PEARSONS_CORRELATION_COEFFICIENT = 4

    # Identifies the Rate of Change (ROC) indicator.
    RATE_OF_CHANGE = 5

    # Identifies the Rate of Change Percent (ROCP) indicator.
    RATE_OF_CHANGE_PERCENT = 6

    # Identifies the Rate of Change Ratio (ROCR / ROCR100) indicator.
    RATE_OF_CHANGE_RATIO = 7

    # Identifies the Simple Moving Average (SMA) indicator.
    SIMPLE_MOVING_AVERAGE = 8

    # Identifies the Standard Deviation (STDEV) indicator.
    STANDARD_DEVIATION = 9

    # Identifies the Triangular Moving Average (TRIMA) indicator.
    TRIANGULAR_MOVING_AVERAGE = 10

    # Identifies the Variance (VAR) indicator.
    VARIANCE = 11

    # Identifies the Weighted Moving Average (WMA) indicator.
    WEIGHTED_MOVING_AVERAGE = 12

    # ── arnaud legoux ──────────────────────────────────────────────────────

    # Identifies the Arnaud Legoux Moving Average (ALMA) indicator.
    ARNAUD_LEGOUX_MOVING_AVERAGE = 13

    # ── donald lambert ─────────────────────────────────────────────────────

    # Identifies the Donald Lambert Commodity Channel Index (CCI) indicator.
    COMMODITY_CHANNEL_INDEX = 14

    # ── gene quong ─────────────────────────────────────────────────────────

    # Identifies the Gene Quong Money Flow Index (MFI) indicator.
    MONEY_FLOW_INDEX = 15

    # ── george lane ────────────────────────────────────────────────────────

    # Identifies the George Lane Stochastic Oscillator (STOCH) indicator.
    STOCHASTIC = 16

    # ── gerald appel ───────────────────────────────────────────────────────

    # Identifies Gerald Appel's Moving Average Convergence Divergence (MACD) indicator.
    MOVING_AVERAGE_CONVERGENCE_DIVERGENCE = 17

    # Identifies the Gerald Appel Percentage Price Oscillator (PPO) indicator.
    PERCENTAGE_PRICE_OSCILLATOR = 18

    # ── igor livshin ───────────────────────────────────────────────────────

    # Identifies the Igor Livshin Balance of Power (BOP) indicator.
    BALANCE_OF_POWER = 19

    # ── jack hutson ────────────────────────────────────────────────────────

    # Identifies Jack Hutson's Triple Exponential Moving Average Oscillator (TRIX) indicator.
    TRIPLE_EXPONENTIAL_MOVING_AVERAGE_OSCILLATOR = 20

    # ── john bollinger ─────────────────────────────────────────────────────

    # Identifies the Bollinger Bands (BB) indicator.
    BOLLINGER_BANDS = 21

    # Identifies John Bollinger's Bollinger Bands Trend (BBTrend) indicator.
    BOLLINGER_BANDS_TREND = 22

    # ── john ehlers ────────────────────────────────────────────────────────

    # Identifies the Ehlers Autocorrelation Indicator (ACI) heatmap, a bank of Pearson
    # correlation coefficients between the current filtered series and a lagged copy
    # of itself, following EasyLanguage listing 8-2.
    AUTO_CORRELATION_INDICATOR = 23

    # Identifies the Ehlers Autocorrelation Periodogram (ACP) heatmap, a discrete Fourier
    # transform of the autocorrelation function over a configurable cycle-period range,
    # following EasyLanguage listing 8-3.
    AUTO_CORRELATION_PERIODOGRAM = 24

    # Identifies the Ehlers Center of Gravity Oscillator (COG) indicator.
    CENTER_OF_GRAVITY_OSCILLATOR = 25

    # Identifies the Ehlers Comb Band-Pass Spectrum (CBPS) heatmap indicator, a bank of
    # 2-pole band-pass filters (one per cycle period) fed by a Butterworth highpass +
    # Super Smoother pre-filter cascade, following EasyLanguage listing 10-1.
    COMB_BAND_PASS_SPECTRUM = 26

    # Identifies the Ehlers Corona Signal To Noise Ratio (CSNR) heatmap indicator, exposing
    # the intensity raster heatmap column and the current SNR mapped into the parameter range.
    CORONA_SIGNAL_TO_NOISE_RATIO = 27

    # Identifies the Ehlers Corona Spectrum (CSPECT) heatmap indicator, exposing the dB
    # heatmap column, the weighted dominant cycle estimate and its 5-sample median.
    CORONA_SPECTRUM = 28

    # Identifies the Ehlers Corona Swing Position (CSWING) heatmap indicator, exposing the
    # intensity raster heatmap column and the current swing position mapped into the parameter range.
    CORONA_SWING_POSITION = 29

    # Identifies the Ehlers Corona Trend Vigor (CTV) heatmap indicator, exposing the intensity
    # raster heatmap column and the current trend vigor scaled into the parameter range.
    CORONA_TREND_VIGOR = 30

    # Identifies the Ehlers Cyber Cycle (CC) indicator.
    CYBER_CYCLE = 31

    # Identifies the Ehlers Discrete Fourier Transform Spectrum (DFTPS) heatmap indicator,
    # a mean-subtracted DFT power spectrum over a configurable cycle-period range.
    DISCRETE_FOURIER_TRANSFORM_SPECTRUM = 32

    # Identifies the Ehlers Dominant Cycle (DC) indicator, exposing raw period, smoothed period and phase.
    DOMINANT_CYCLE = 33

    # Identifies the Ehlers Fractal Adaptive Moving Average (FRAMA) indicator.
    FRACTAL_ADAPTIVE_MOVING_AVERAGE = 34

    # Identifies the Ehlers Hilbert Transformer Instantaneous Trend Line (HTITL) indicator,
    # exposing trend value and dominant cycle period.
    HILBERT_TRANSFORMER_INSTANTANEOUS_TREND_LINE = 35

    # Identifies the Ehlers Instantaneous Trend Line (iTrend) indicator.
    INSTANTANEOUS_TREND_LINE = 36

    # Identifies the Ehlers MESA Adaptive Moving Average (MAMA) indicator.
    MESA_ADAPTIVE_MOVING_AVERAGE = 37

    # Identifies the Ehlers Roofing Filter indicator.
    ROOFING_FILTER = 38

    # Identifies the Ehlers Sine Wave (SW) indicator, exposing sine value, lead sine,
    # band, dominant cycle period and phase.
    SINE_WAVE = 39

    # Identifies the Ehlers Super Smoother (SS) indicator.
    SUPER_SMOOTHER = 40

    # Identifies the Ehlers Trend / Cycle Mode (TCM) indicator, exposing the trend/cycle
    # value (+1 in trend, -1 in cycle), trend/cycle mode flags, instantaneous trend line,
    # sine wave, lead sine wave, dominant cycle period and phase.
    TREND_CYCLE_MODE = 41

    # Identifies the Ehlers Zero-lag Error-Correcting Exponential Moving Average (ZECEMA) indicator.
    ZERO_LAG_ERROR_CORRECTING_EXPONENTIAL_MOVING_AVERAGE = 42

    # Identifies the Ehlers Zero-lag Exponential Moving Average (ZEMA) indicator.
    ZERO_LAG_EXPONENTIAL_MOVING_AVERAGE = 43

    # Identifies the Ehlers Transformed Discrete Fourier Transform Spectrum (TDFTS)
    # heatmap indicator, exposing the transformed dB spectrum and dominant cycle period.
    TRANSFORMED_DISCRETE_FOURIER_TRANSFORM_SPECTRUM = 138

    # Identifies the Ehlers Autocorrelation Heatmap (ACH) indicator, a signed
    # Pearson lag-correlation map of Ultimate-Smoother prices.
    AUTO_CORRELATION_HEATMAP = 139

    # Identifies the Ehlers Roofed Autocorrelation Heatmap (RACH) indicator, a
    # roofed Pearson lag-correlation map rescaled to [0, 1] across [min_lag, max_lag].
    ROOFED_AUTO_CORRELATION_HEATMAP = 140

    # Identifies Ehlers' Filter Bank Spectrum (FBS) indicator, a channelized
    # bandpass dB spectrum with dominant cycle and tuned sine/cosine outputs.
    FILTER_BANK_SPECTRUM = 141

    # Identifies Ehlers' Griffiths Spectrum (GS) indicator, a normalized
    # adaptive LMS all-pole power spectrum with instantaneous peak period.
    GRIFFITHS_SPECTRUM = 142

    # Identifies Ehlers' Griffiths Dominant Cycle (GDC) indicator, the
    # slew-limited peak period of the unsmoothed adaptive LMS all-pole spectrum.
    GRIFFITHS_DOMINANT_CYCLE = 143

    # Identifies Ehlers' Griffiths Predictor (GP) indicator, a band-limited
    # AGC-normalized adaptive LMS signal with multi-step linear prediction.
    GRIFFITHS_PREDICTOR = 144

    # Identifies Ehlers' Band-Pass Indicator (BPI), a fixed-period band-pass
    # resonator with AGC peak normalization and high-passed leading trigger.
    BAND_PASS_INDICATOR = 145

    # Identifies Ehlers' Decycler (DCCL) indicator, a single-pole low-pass
    # trend filter formed by high-pass cancellation.
    DECYCLER = 146

    # Identifies Ehlers' Decycler Oscillator (DCCLOSC) indicator, subtracting
    # two two-pole high-pass filters to display trend transitions as an oscillator.
    DECYCLER_OSCILLATOR = 147

    # Identifies Ehlers' Hurst Coefficient (HURST) indicator, estimating
    # market structure via half-window box-counting fractal dimension and SuperSmoother.
    HURST_COEFFICIENT = 148

    # Identifies Ehlers' Empirical Mode Decomposition (EMD) indicator, separating
    # cycle and trend modes via two-pole bandpass filtering and held-extremum envelopes.
    EMPIRICAL_MODE_DECOMPOSITION = 149

    # Identifies Ehlers' Deviation-Scaled Moving Average (DSMA) indicator, an
    # RMS-normalized SuperSmoother adaptive moving average.
    DEVIATION_SCALED_MOVING_AVERAGE = 150

    # Identifies Ehlers' Deviation-Scaled Oscillator (DSOSC) indicator, an
    # RMS-normalized SuperSmoother oscillator.
    DEVIATION_SCALED_OSCILLATOR = 151

    # Identifies Ehlers' Ultimate Smoother (ULSM) indicator, a second-order
    # low-pass filter formed by subtracting a two-pole high-pass response.
    ULTIMATE_SMOOTHER = 152

    # Identifies Ehlers' Ultimate Oscillator (ULOSC) indicator, an RMS-normalized
    # difference of two parallel second-order high-pass filters.
    ULTIMATE_OSCILLATOR_EHLERS = 153

    # Identifies Ehlers' Ultimate Bands (ULB) indicator, an Ultimate Smoother
    # center line bounded by same-bar residual RMS bands.
    ULTIMATE_BANDS = 154

    # Identifies Ehlers' Ultimate Channel (ULCH) indicator, pairing an Ultimate
    # Smoother center line with an Ultimate Smoother smoothed-true-range envelope.
    ULTIMATE_CHANNEL = 155

    # Identifies Ehlers' Ultimate Strength Index (ULSI) indicator, a low-lag
    # normalized balance of Ultimate Smoother-filtered upward and downward strengths.
    ULTIMATE_STRENGTH_INDEX = 156

    # Identifies Ehlers' Universal Oscillator (UNOSC) indicator, combining two-bar
    # whitening, SuperSmoother filtering, and peak-envelope AGC normalization.
    UNIVERSAL_OSCILLATOR = 157

    # Identifies Ehlers' Synthetic Oscillator (SYOSC) indicator, synthesizing a
    # bounded sine-wave oscillator from measured dominant cycle and bandpass resets.
    SYNTHETIC_OSCILLATOR = 158

    # Identifies Ehlers' Elegant Oscillator (ELOSC) indicator, combining two-bar
    # whitening, 50-bar RMS normalization, inverse Fisher soft-limiting, and SuperSmoother filtering.
    ELEGANT_OSCILLATOR = 159

    # Identifies Ehlers' Cybernetic Oscillator (CYOSC) indicator, cascading a
    # second-order high-pass filter and SuperSmoother normalized by a 100-bar RMS.
    CYBERNETIC_OSCILLATOR = 160

    # Identifies Ehlers' Reflex (REFL) indicator, a chord-detrended SuperSmoother
    # oscillator normalized by an exponential root mean square.
    REFLEX = 161

    # Identifies Ehlers' Trendflex (TRFL) indicator, a trend-retaining SuperSmoother
    # oscillator normalized by an exponential root mean square.
    TRENDFLEX = 162

    # Identifies Ehlers' Projected Moving Average (PMA) indicator.
    PROJECTED_MOVING_AVERAGE = 163

    # Identifies Ehlers' Laguerre Filter (LGFIL) indicator.
    LAGUERRE_FILTER = 164

    # Identifies Ehlers' Laguerre Oscillator (LGOSC) indicator.
    LAGUERRE_OSCILLATOR = 165

    # Identifies Ehlers' Moving Average Difference (MAD) indicator.
    MOVING_AVERAGE_DIFFERENCE = 166

    # Identifies Ehlers' Moving Average Difference-Hann (MADH) indicator.
    MOVING_AVERAGE_DIFFERENCE_HANN = 167

    # Identifies Ehlers' Autocorrelation Reversals (ACR) indicator.
    AUTO_CORRELATION_REVERSALS = 168

    # Identifies Ehlers' Correlation Angle (CORA) indicator.
    CORRELATION_ANGLE = 169

    # Identifies Ehlers' Correlation Trend (CORT) indicator.
    CORRELATION_TREND = 170

    # Identifies Ehlers' Voss Predictive Filter (VOSS) indicator.
    VOSS_PREDICTIVE_FILTER = 171

    # Identifies Ehlers' Recursive Median Filter (RMF) indicator.
    RECURSIVE_MEDIAN_FILTER = 172

    # Identifies Ehlers' Median-Average Adaptive Filter (MAAF) indicator.
    MEDIAN_AVERAGE_ADAPTIVE_FILTER = 173

    # Identifies Ehlers' AutoTune Filter (AUTF) indicator.
    AUTO_TUNE_FILTER = 174

    # Identifies Ehlers' One Euro Filter (OEF) indicator.
    ONE_EURO_FILTER = 175

    # Identifies Ehlers' Super Passband Filter (SPBF) indicator.
    SUPER_PASSBAND_FILTER = 176

    # Identifies Ehlers' Truncated Bandpass Filter (TBPF) indicator.
    TRUNCATED_BANDPASS_FILTER = 177

    # Identifies Ehlers' Jack and Jill (JNJ) indicator.
    JACK_AND_JILL = 178

    # Identifies Ehlers' Quotient Transform (QUOTR) indicator.
    QUOTIENT_TRANSFORM = 179

    # Identifies Ehlers' Fourier Series Analysis (FSA) indicator.
    FOURIER_SERIES_ANALYSIS = 180

    # Identifies Ehlers' AM Detector (AMD) indicator.
    AM_DETECTOR = 181

    # Identifies Ehlers' FM Demodulator (FMD) indicator.
    FM_DEMODULATOR = 182

    # Identifies Ehlers' Reversion Index (REVI) indicator.
    REVERSION_INDEX = 183

    # Identifies Ehlers' Relative Vigor Index (RVI) indicator.
    RELATIVE_VIGOR_INDEX = 184

    # Identifies Ehlers' Continuation Index (CONI) indicator.
    CONTINUATION_INDEX = 185

    # Identifies Ehlers' Even Better Sinewave (EBS) indicator.
    EVEN_BETTER_SINEWAVE = 186

    # Identifies Ehlers' Hilbert Transformer Indicator (HTI).
    HILBERT_TRANSFORMER_INDICATOR = 187

    # Identifies Ehlers' MESA Stochastic (MESTO) indicator.
    MESA_STOCHASTIC = 188

    # Identifies Ehlers' Swiss Army Knife (SAKN).
    SWISS_ARMY_KNIFE = 189

    # Identifies Ehlers' Fisher Adaptive Relative Strength Index (FARSI).
    FISHER_ADAPTIVE_RELATIVE_STRENGTH_INDEX = 190

    # Identifies Ehlers' Fisher Deviation-Scaled Oscillator (FDSO).
    FISHER_DEVIATION_SCALED_OSCILLATOR = 191

    # Identifies Ehlers' Inverse Fisher Adaptive Stochastic (IFAST).
    INVERSE_FISHER_ADAPTIVE_STOCHASTIC = 192

    # Identifies Ehlers' Inverse Fisher Cyber Cycle (IFCC).
    INVERSE_FISHER_CYBER_CYCLE = 193

    # Identifies Ehlers' Directional Movement Hann (DMH).
    DIRECTIONAL_MOVEMENT_HANN = 194
    RSI_HANN = 195
    # Identifies Ehlers' RSI with Noise Elimination Technology (RSIN).
    RSI_NET = 196
    # Identifies Ehlers' Rocket RSI (RORSI).
    ROCKET_RSI = 197
    # Identifies Ehlers' My RSI (MYRSI).
    MY_RSI = 198
    # Identifies Ehlers' Modified Relative Strength Index (MODRSI).
    MODIFIED_RELATIVE_STRENGTH_INDEX = 199
    # Identifies Ehlers' Adaptive Relative Strength Index (ADARSI).
    ADAPTIVE_RELATIVE_STRENGTH_INDEX = 200

    # Identifies Ehlers' Adaptive SuperSmoother (ADASUS).
    ADAPTIVE_SUPER_SMOOTHER = 201

    # Identifies Ehlers' Adaptive Stochastic (ADASTO).
    ADAPTIVE_STOCHASTIC = 202

    # Identifies Ehlers’ Adaptive Band-Pass Indicator (ADABPI).
    ADAPTIVE_BAND_PASS_INDICATOR = 203

    # Identifies Ehlers' Adaptive Commodity Channel Index (ADACCI).
    ADAPTIVE_COMMODITY_CHANNEL_INDEX = 204

    # Identifies Ehlers' Swami Commodity Channel Index (SWACCI).
    SWAMI_COMMODITY_CHANNEL_INDEX = 205

    # Identifies Ehlers' Swami Relative Strength Index (SWARSI).
    SWAMI_RELATIVE_STRENGTH_INDEX = 206

    # Identifies Ehlers' Swami Stochastic (SWASTO).
    SWAMI_STOCHASTIC = 207

    # Identifies Ehlers' Swami Aroon (SWAARO).
    SWAMI_AROON = 208

    # Identifies Ehlers' Swami Convolution (SWACON).
    SWAMI_CONVOLUTION = 209

    # Identifies Ehlers' Swami Market Mode (SWAMAM).
    SWAMI_MARKET_MODE = 210

    # Ehlers' Swami Swing Wave (SWASW).
    SWAMI_SWING_WAVE = 211

    # Identifies Ehlers' Reverse EMA (REEMA).
    REVERSE_EMA = 212

    # ── joseph granville ───────────────────────────────────────────────────

    # Identifies the Joseph Granville On-Balance Volume (OBV) indicator.
    ON_BALANCE_VOLUME = 44

    # ── larry williams ─────────────────────────────────────────────────────

    # Identifies the Larry Williams Ultimate Oscillator (ULTOSC) indicator.
    ULTIMATE_OSCILLATOR = 45

    # Identifies the Larry Williams Williams %R (WILL%R) indicator.
    WILLIAMS_PERCENT_R = 46


    # ── lars von thienen ──────────────────────────────────────────────────

    # Lars von Thienen: bartels-periodicity-score.
    BARTELS_PERIODICITY_SCORE = 120

    # Lars von Thienen: complete-cycle-scanner.
    COMPLETE_CYCLE_SCANNER = 121

    # Lars von Thienen: composite-cycle.
    COMPOSITE_CYCLE = 122

    # Lars von Thienen: cycle-phase-score.
    CYCLE_PHASE_SCORE = 123

    # Lars von Thienen: cycle-polarity.
    CYCLE_POLARITY = 124

    # Lars von Thienen: cycle-strength.
    CYCLE_STRENGTH = 125

    # Lars von Thienen: cycle-swing-momentum.
    CYCLE_SWING_MOMENTUM = 126

    # Lars von Thienen: cyclic-smoothed-relative-strength-index.
    CYCLIC_SMOOTHED_RELATIVE_STRENGTH_INDEX = 127

    # Lars von Thienen: detrended-rhythm-oscillators.
    DETRENDED_RHYTHM_OSCILLATORS = 128

    # Lars von Thienen: dominant-market-vibration.
    DOMINANT_MARKET_VIBRATION = 129

    # Lars von Thienen: dynamic-cycle-explorer.
    DYNAMIC_CYCLE_EXPLORER = 130

    # Lars von Thienen: goertzel-cycle-spectrum.
    GOERTZEL_CYCLE_SPECTRUM = 131

    # Lars von Thienen: hodrick-prescott-smoothing-and-detrending.
    HODRICK_PRESCOTT_SMOOTHING_AND_DETRENDING = 132

    # Lars von Thienen: metonic-relative-strength-index.
    METONIC_RELATIVE_STRENGTH_INDEX = 133

    # Lars von Thienen: metonic-sentiment-index.
    METONIC_SENTIMENT_INDEX = 134

    # Lars von Thienen: metonic-williams-percent-r.
    METONIC_WILLIAMS_PERCENT_R = 135

    # Lars von Thienen: phasing-oscillator.
    PHASING_OSCILLATOR = 136

    # Lars von Thienen: zero-lag-exponential-moving-average.
    LARS_VON_THIENEN_ZERO_LAG_EXPONENTIAL_MOVING_AVERAGE = 137


    # ── manfred durschner ──────────────────────────────────────────────────

    # Identifies the New Moving Average (NMA) indicator by Durschner.
    NEW_MOVING_AVERAGE = 47

    # ── marc chaikin ───────────────────────────────────────────────────────

    # Identifies the Marc Chaikin Advance-Decline (A/D) indicator.
    ADVANCE_DECLINE = 48

    # Identifies the Marc Chaikin Advance-Decline Oscillator (ADOSC) indicator.
    ADVANCE_DECLINE_OSCILLATOR = 49

    # ── mark jurik ─────────────────────────────────────────────────────────

    # Identifies the Jurik Adaptive Relative Trend Strength Index (JARSX) indicator.
    JURIK_ADAPTIVE_RELATIVE_TREND_STRENGTH_INDEX = 50

    # Identifies the Jurik Adaptive Zero Lag Velocity (JAVEL) indicator.
    JURIK_ADAPTIVE_ZERO_LAG_VELOCITY = 51

    # Identifies the Jurik Commodity Channel Index (JCCX) indicator.
    JURIK_COMMODITY_CHANNEL_INDEX = 52

    # Identifies the Jurik Composite Fractal Behavior Index (CFB) indicator.
    JURIK_COMPOSITE_FRACTAL_BEHAVIOR_INDEX = 53

    # Identifies the Jurik Directional Movement Index (DMX) indicator.
    JURIK_DIRECTIONAL_MOVEMENT_INDEX = 54

    # Identifies the Jurik Fractal Adaptive Zero Lag Velocity (JVELCFB) indicator.
    JURIK_FRACTAL_ADAPTIVE_ZERO_LAG_VELOCITY = 55

    # Identifies the Jurik Moving Average (JMA) indicator.
    JURIK_MOVING_AVERAGE = 56

    # Identifies the Jurik Relative Trend Strength Index (RSX) indicator.
    JURIK_RELATIVE_TREND_STRENGTH_INDEX = 57

    # Identifies the Jurik Turning Point Oscillator (JTPO) indicator.
    JURIK_TURNING_POINT_OSCILLATOR = 58

    # Identifies the Jurik Wavelet Sampler (WAV) indicator.
    JURIK_WAVELET_SAMPLER = 59

    # Identifies the Jurik Zero Lag Velocity (VEL) indicator.
    JURIK_ZERO_LAG_VELOCITY = 60

    # ── patrick mulloy ─────────────────────────────────────────────────────

    # Identifies the Double Exponential Moving Average (DEMA) indicator.
    DOUBLE_EXPONENTIAL_MOVING_AVERAGE = 61

    # Identifies the Triple Exponential Moving Average (TEMA) indicator.
    TRIPLE_EXPONENTIAL_MOVING_AVERAGE = 62

    # ── perry kaufman ──────────────────────────────────────────────────────

    # Identifies the Kaufman Adaptive Moving Average (KAMA) indicator.
    KAUFMAN_ADAPTIVE_MOVING_AVERAGE = 63

    # ── tim tillson ────────────────────────────────────────────────────────

    # Identifies the T2 Exponential Moving Average (T2EMA) indicator.
    T2_EXPONENTIAL_MOVING_AVERAGE = 64

    # Identifies the T3 Exponential Moving Average (T3EMA) indicator.
    T3_EXPONENTIAL_MOVING_AVERAGE = 65

    # ── tushar chande ──────────────────────────────────────────────────────

    # Identifies the Tushar Chande Aroon (AROON) indicator.
    AROON = 66

    # Identifies the Chande Momentum Oscillator (CMO) indicator.
    CHANDE_MOMENTUM_OSCILLATOR = 67

    # Identifies the Tushar Chande Stochastic RSI (STOCHRSI) indicator.
    STOCHASTIC_RELATIVE_STRENGTH_INDEX = 68

    # ── vladimir kravchuk ──────────────────────────────────────────────────

    # Identifies Vladimir Kravchuk's Adaptive Trend and Cycle Filter (ATCF) suite: a bank
    # of five FIR filters (FATL, SATL, RFTL, RSTL, RBCI) plus three composites (FTLM, STLM, PCCI).
    ADAPTIVE_TREND_AND_CYCLE_FILTER = 69

    # ── welles wilder ──────────────────────────────────────────────────────

    # Identifies the Welles Wilder Average Directional Movement Index (ADX) indicator.
    AVERAGE_DIRECTIONAL_MOVEMENT_INDEX = 70

    # Identifies the Welles Wilder Average Directional Movement Index Rating (ADXR) indicator.
    AVERAGE_DIRECTIONAL_MOVEMENT_INDEX_RATING = 71

    # Identifies the Welles Wilder Average True Range (ATR) indicator.
    AVERAGE_TRUE_RANGE = 72

    # Identifies the Welles Wilder Directional Indicator Minus (-DI) indicator.
    DIRECTIONAL_INDICATOR_MINUS = 73

    # Identifies the Welles Wilder Directional Indicator Plus (+DI) indicator.
    DIRECTIONAL_INDICATOR_PLUS = 74

    # Identifies the Welles Wilder Directional Movement Index (DX) indicator.
    DIRECTIONAL_MOVEMENT_INDEX = 75

    # Identifies the Welles Wilder Directional Movement Minus (-DM) indicator.
    DIRECTIONAL_MOVEMENT_MINUS = 76

    # Identifies the Welles Wilder Directional Movement Plus (+DM) indicator.
    DIRECTIONAL_MOVEMENT_PLUS = 77

    # Identifies the Welles Wilder Normalized Average True Range (NATR) indicator.
    NORMALIZED_AVERAGE_TRUE_RANGE = 78

    # Identifies the Welles Wilder Parabolic Stop And Reverse (SAR) indicator.
    PARABOLIC_STOP_AND_REVERSE = 79

    # Identifies the Relative Strength Index (RSI) indicator.
    RELATIVE_STRENGTH_INDEX = 80

    # Identifies the Welles Wilder True Range (TR) indicator.
    TRUE_RANGE = 81

    # ── custom ────────────────────────────────────────────────────────────

    # Identifies the Goertzel power spectrum (GOERTZEL) indicator.
    GOERTZEL_SPECTRUM = 82

    # Identifies the Maximum Entropy Spectrum (MESPECT) heatmap indicator, a Burg
    # maximum-entropy auto-regressive power spectrum over a configurable cycle-period range.
    MAXIMUM_ENTROPY_SPECTRUM = 83

    # ── jean-philippe poton ───────────────────────────────────────────────

    # Identifies the Fractal Dimension Index (FDI) indicator.
    FRACTAL_DIMENSION_INDEX = 84

    # Identifies the Fractal Graph Dimension Index (FGDI) indicator.
    FRACTAL_GRAPH_DIMENSION_INDEX = 85

    # Identifies the Fractal Adaptive Simple Moving Average (FRASMA) indicator.
    FRACTAL_ADAPTIVE_SIMPLE_MOVING_AVERAGE = 86

    # Identifies the Fractal Adaptive Simple Moving Average 2 (FRASMA2) indicator.
    FRACTAL_ADAPTIVE_SIMPLE_MOVING_AVERAGE_2 = 87

    # Identifies the RS Fractal Adaptive Simple Moving Average (RSFRASMA) indicator.
    RESCALED_FRACTAL_ADAPTIVE_SIMPLE_MOVING_AVERAGE = 88

    # Identifies the Fractal Bands (FBAN) indicator.
    FRACTAL_BANDS = 89

    # Identifies the Fractal Bands Hybride Adaptive (FBANHA) indicator.
    FRACTAL_BANDS_HYBRIDE_ADAPTIVE = 90

    # Identifies the Fractional Bands (FCTBAN) indicator.
    FRACTIONAL_BANDS = 91

    # Identifies the Hurst Difference (HURDIF) indicator.
    HURST_DIFFERENCE = 92

    # ── doug schaff ───────────────────────────────────────────────────────

    # Identifies the Doug Schaff Schaff Trend Cycle (STC) indicator.
    SCHAFF_TREND_CYCLE = 93

    # ── don mak ───────────────────────────────────────────────────────────

    # Identifies the Don Mak Adaptive Exponential Moving Average (AEMA) indicator.
    ADAPTIVE_EXPONENTIAL_MOVING_AVERAGE = 94

    # Identifies the Don Mak Instantaneous Sine Wave Period (ISWP) indicator.
    INSTANTANEOUS_SINE_WAVE_PERIOD = 95

    # Identifies the Don Mak Polynomial Fit Derivative (PFD) indicator.
    POLYNOMIAL_FIT_DERIVATIVE = 96

    # Identifies the Don Mak Mexican Hat Wavelet (MHW) indicator.
    MEXICAN_HAT_WAVELET = 97

    # Identifies the Don Mak Sinc Wavelet Band-Pass (SWB) indicator.
    SINC_WAVELET_BANDPASS = 98

    # Identifies the Don Mak Modified Exponential Moving Average (MEMA) indicator.
    MODIFIED_EXPONENTIAL_MOVING_AVERAGE = 99

    # Identifies the Don Mak Velocity-Corrected Exponential Moving Average (VCEMA) indicator.
    VELOCITY_CORRECTED_EXPONENTIAL_MOVING_AVERAGE = 100

    # Identifies the Don Mak Polynomial Forecast (POF) indicator.
    POLYNOMIAL_FORECAST = 101

    # Identifies the Don Mak Parabolic Vertex (PVTX) indicator.
    PARABOLIC_VERTEX = 102

    # Identifies the Don Mak Cubic Vertex (CVTX) indicator.
    CUBIC_VERTEX = 103

    # ── raymond lee ───────────────────────────────────────────────────────

    # Identifies the Raymond Lee Quantum Price Levels (QPL) indicator.
    QUANTUM_PRICE_LEVELS = 104

    # ── zurab silagadze ───────────────────────────────────────────────────

    # Identifies the Zurab Silagadze Moving Mini-Max (MMM) indicator.
    MOVING_MINI_MAX = 105

    # ── william blau ──────────────────────────────────────────────────────

    # Identifies the William Blau True Strength Index (TSI) indicator.
    TRUE_STRENGTH_INDEX = 106

    # Identifies the William Blau Ergodic Oscillator (ERGODIC) indicator.
    ERGODIC_OSCILLATOR = 107

    # Identifies the William Blau Mean Deviation Index (MDI) indicator.
    MEAN_DEVIATION_INDEX = 108

    # Identifies the William Blau MACD Index (MACDI) indicator.
    MACD_INDEX = 109

    # Identifies the William Blau Double-Smoothed Momenta (DM) indicator.
    DOUBLE_SMOOTHED_MOMENTA = 110

    # Identifies the William Blau Candlestick Momentum Index (CMI) indicator.
    CANDLESTICK_MOMENTUM_INDEX = 111

    # Identifies the William Blau Candlestick Strength Index (CSI) indicator.
    CANDLESTICK_STRENGTH_INDEX = 112

    # Identifies the William Blau Stochastic Momentum Index (SMI) indicator.
    STOCHASTIC_MOMENTUM_INDEX = 113

    # Identifies the William Blau Double Smoothed Stochastic (DSS) indicator.
    DOUBLE_SMOOTHED_STOCHASTIC = 114

    # Identifies the William Blau Directional Trend Index (DTI) indicator.
    DIRECTIONAL_TREND_INDEX = 115

    # Identifies the William Blau Tick Volume Indicator (TVI) indicator.
    TICK_VOLUME_INDICATOR = 116

    # Identifies the William Blau Slope Divergence TSI Filter (SDTSI) indicator.
    SLOPE_DIVERGENCE_TSI_FILTER = 117

    # Identifies the William Blau ADX-Type Filter (ATF) indicator.
    ADX_TYPE_FILTER = 118

    # Identifies the William Blau Nonambiguous Trend Filter (NTF) indicator.
    NONAMBIGUOUS_TREND_FILTER = 119
