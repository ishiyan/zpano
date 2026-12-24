package core

import (
	"bytes"
	"fmt"
)

// Identifier identifies an indicator by enumerating all implemented indicators.
type Identifier int

const (
	// ── common ────────────────────────────────────────────────────────────

	// AbsolutePriceOscillator identifies the Absolute Price Oscillator (APO) indicator.
	AbsolutePriceOscillator Identifier = iota + 1

	// ExponentialMovingAverage identifies the Exponential Moving Average (EMA) indicator.
	ExponentialMovingAverage

	// LinearRegression identifies the Linear Regression (LINEARREG) indicator.
	LinearRegression

	// Momentum identifies the momentum (MOM) indicator.
	Momentum

	// PearsonsCorrelationCoefficient identifies the Pearson's Correlation Coefficient (CORREL) indicator.
	PearsonsCorrelationCoefficient

	// RateOfChange identifies the Rate of Change (ROC) indicator.
	RateOfChange

	// RateOfChangePercent identifies the Rate of Change Percent (ROCP) indicator.
	RateOfChangePercent

	// RateOfChangeRatio identifies the Rate of Change Ratio (ROCR / ROCR100) indicator.
	RateOfChangeRatio

	// SimpleMovingAverage identifies the Simple Moving Average (SMA) indicator.
	SimpleMovingAverage

	// StandardDeviation identifies the Standard Deviation (STDEV) indicator.
	StandardDeviation

	// TriangularMovingAverage identifies the Triangular Moving Average (TRIMA) indicator.
	TriangularMovingAverage

	// Variance identifies the Variance (VAR) indicator.
	Variance

	// WeightedMovingAverage identifies the Weighted Moving Average (WMA) indicator.
	WeightedMovingAverage

	// ── arnaud legoux ──────────────────────────────────────────────────────

	// ArnaudLegouxMovingAverage identifies the Arnaud Legoux Moving Average (ALMA) indicator.
	ArnaudLegouxMovingAverage

	// ── donald lambert ─────────────────────────────────────────────────────

	// CommodityChannelIndex identifies the Donald Lambert Commodity Channel Index (CCI) indicator.
	CommodityChannelIndex

	// ── gene quong ─────────────────────────────────────────────────────────

	// MoneyFlowIndex identifies the Gene Quong Money Flow Index (MFI) indicator.
	MoneyFlowIndex

	// ── george lane ────────────────────────────────────────────────────────

	// Stochastic identifies the George Lane Stochastic Oscillator (STOCH) indicator.
	Stochastic

	// ── gerald appel ───────────────────────────────────────────────────────

	// MovingAverageConvergenceDivergence identifies Gerald Appel's Moving Average Convergence Divergence (MACD) indicator.
	MovingAverageConvergenceDivergence

	// PercentagePriceOscillator identifies the Gerald Appel Percentage Price Oscillator (PPO) indicator.
	PercentagePriceOscillator

	// ── igor livshin ───────────────────────────────────────────────────────

	// BalanceOfPower identifies the Igor Livshin Balance of Power (BOP) indicator.
	BalanceOfPower

	// ── jack hutson ────────────────────────────────────────────────────────

	// TripleExponentialMovingAverageOscillator identifies Jack Hutson's Triple Exponential Moving Average Oscillator (TRIX) indicator.
	TripleExponentialMovingAverageOscillator

	// ── john bollinger ─────────────────────────────────────────────────────

	// BollingerBands identifies the Bollinger Bands (BB) indicator.
	BollingerBands

	// BollingerBandsTrend identifies John Bollinger's Bollinger Bands Trend (BBTrend) indicator.
	BollingerBandsTrend

	// ── john ehlers ────────────────────────────────────────────────────────

	// AutoCorrelationIndicator identifies the Autocorrelation Indicator (aci)
	// heat-map of Pearson correlation coefficients between the current filtered
	// series and a lagged copy of itself, following Ehlers' EasyLanguage listing 8-2.
	AutoCorrelationIndicator

	// AutoCorrelationPeriodogram identifies the Autocorrelation Periodogram (acp)
	// heat-map of cyclic activity estimated via a discrete Fourier transform of the
	// autocorrelation function, following Ehlers' EasyLanguage listing 8-3.
	AutoCorrelationPeriodogram

	// CenterOfGravityOscillator identifies the Ehlers Center of Gravity (COG) oscillator indicator.
	CenterOfGravityOscillator

	// CombBandPassSpectrum identifies the Comb Band-Pass Spectrum (cbps) indicator,
	// a heat-map of cyclic activity estimated via a bank of 2-pole band-pass filters,
	// one per integer cycle period, following Ehlers' EasyLanguage listing 10-1.
	CombBandPassSpectrum

	// CoronaSignalToNoiseRatio identifies the Ehlers Corona Signal-to-Noise Ratio (CSNR) indicator, a heat-map
	// of SNR plus a smoothed SNR scalar line.
	CoronaSignalToNoiseRatio

	// CoronaSpectrum identifies the Ehlers Corona Spectrum (CSPECT) indicator, a heat-map of cyclic activity
	// over a cycle-period range together with the dominant cycle period and its 5-sample median.
	CoronaSpectrum

	// CoronaSwingPosition identifies the Ehlers Corona Swing Position (CSWING) indicator, a heat-map of swing
	// position with a scalar swing-position line.
	CoronaSwingPosition

	// CoronaTrendVigor identifies the Ehlers Corona Trend Vigor (CTV) indicator, a heat-map of trend vigor
	// with a scalar trend-vigor line.
	CoronaTrendVigor

	// CyberCycle identifies the Ehlers Cyber Cycle (CC) indicator.
	CyberCycle

	// DiscreteFourierTransformSpectrum identifies the Discrete Fourier Transform Spectrum
	// (psDft) indicator, a heat-map of cyclic activity estimated via a discrete Fourier
	// transform over a sliding window.
	DiscreteFourierTransformSpectrum

	// DominantCycle identifies the Ehlers Dominant Cycle (DC) indicator, exposing raw period, smoothed period and phase.
	DominantCycle

	// FractalAdaptiveMovingAverage identifies the Ehlers Fractal Adaptive Moving Average (FRAMA) indicator.
	FractalAdaptiveMovingAverage

	// HilbertTransformerInstantaneousTrendLine identifies the Ehlers Hilbert Transformer Instantaneous Trend Line (HTITL) indicator,
	// exposing the trend line value and the smoothed dominant cycle period.
	HilbertTransformerInstantaneousTrendLine

	// InstantaneousTrendLine identifies the Ehlers Instantaneous Trend Line (iTrend) indicator.
	InstantaneousTrendLine

	// MesaAdaptiveMovingAverage identifies the Ehlers MESA Adaptive Moving Average (MAMA) indicator.
	MesaAdaptiveMovingAverage

	// RoofingFilter identifies the Ehlers Roofing Filter indicator.
	RoofingFilter

	// SineWave identifies the Ehlers Sine Wave (SW) indicator, exposing sine value, lead sine, band, dominant cycle period and phase.
	SineWave

	// SuperSmoother identifies the Ehlers Super Smoother (SS) indicator.
	SuperSmoother

	// TrendCycleMode identifies the Ehlers Trend / Cycle Mode (TCM) indicator, exposing the trend/cycle value
	// (+1 in trend, −1 in cycle), trend/cycle mode flags, instantaneous trend line, sine wave, lead sine wave,
	// dominant cycle period and phase.
	TrendCycleMode

	// ZeroLagErrorCorrectingExponentialMovingAverage identifies the Ehlers Zero-lag Error-Correcting Exponential Moving Average (ZECEMA) indicator.
	ZeroLagErrorCorrectingExponentialMovingAverage

	// ZeroLagExponentialMovingAverage identifies the Ehlers Zero-lag Exponential Moving Average (ZEMA) indicator.
	ZeroLagExponentialMovingAverage

	// TransformedDiscreteFourierTransformSpectrum identifies Ehlers' Transformed Discrete Fourier Transform Spectrum (TDFTS) indicator.
	TransformedDiscreteFourierTransformSpectrum Identifier = 139

	// AutoCorrelationHeatmap identifies Ehlers' Autocorrelation Heatmap (ACH) indicator.
	AutoCorrelationHeatmap Identifier = 140

	// RoofedAutoCorrelationHeatmap identifies Ehlers' Roofed Autocorrelation Heatmap (RACH) indicator.
	RoofedAutoCorrelationHeatmap Identifier = 141

	// FilterBankSpectrum identifies Ehlers' Filter Bank Spectrum (FBS) indicator.
	FilterBankSpectrum Identifier = 142

	// GriffithsSpectrum identifies Ehlers' Griffiths Spectrum (GS) indicator.
	GriffithsSpectrum Identifier = 143

	// GriffithsDominantCycle identifies Ehlers' Griffiths Dominant Cycle (GDC) indicator.
	GriffithsDominantCycle Identifier = 144

	// GriffithsPredictor identifies Ehlers' Griffiths Predictor (GP) indicator.
	GriffithsPredictor Identifier = 145

	// BandPassIndicator identifies Ehlers' Band-Pass Indicator (BPI).
	BandPassIndicator Identifier = 146

	// Decycler identifies Ehlers' Decycler (DCCL) indicator.
	Decycler Identifier = 147

	// DecyclerOscillator identifies Ehlers' Decycler Oscillator (DCCLOSC) indicator.
	DecyclerOscillator Identifier = 148

	// HurstCoefficient identifies Ehlers' Hurst Coefficient (HURST) indicator.
	HurstCoefficient Identifier = 149

	// EmpiricalModeDecomposition identifies Ehlers' Empirical Mode Decomposition (EMD) indicator.
	EmpiricalModeDecomposition Identifier = 150

	// DeviationScaledMovingAverage identifies Ehlers' Deviation-Scaled Moving Average (DSMA) indicator.
	DeviationScaledMovingAverage Identifier = 151

	// DeviationScaledOscillator identifies Ehlers' Deviation-Scaled Oscillator (DSOSC) indicator.
	DeviationScaledOscillator Identifier = 152

	// UltimateSmoother identifies Ehlers' Ultimate Smoother (ULSM) indicator.
	UltimateSmoother Identifier = 153

	// UltimateOscillatorEhlers identifies Ehlers' Ultimate Oscillator (ULOSC) indicator.
	UltimateOscillatorEhlers Identifier = 154

	// UltimateBands identifies Ehlers' Ultimate Bands (ULB) indicator.
	UltimateBands Identifier = 155

	// UltimateChannel identifies Ehlers' Ultimate Channel (ULCH) indicator.
	UltimateChannel Identifier = 156

	// UltimateStrengthIndex identifies Ehlers' Ultimate Strength Index (ULSI) indicator.
	UltimateStrengthIndex Identifier = 157

	// UniversalOscillator identifies Ehlers' Universal Oscillator (UNOSC) indicator.
	UniversalOscillator Identifier = 158

	// SyntheticOscillator identifies Ehlers' Synthetic Oscillator (SYOSC) indicator.
	SyntheticOscillator Identifier = 159

	// ElegantOscillator identifies Ehlers' Elegant Oscillator (ELOSC) indicator.
	ElegantOscillator Identifier = 160

	// CyberneticOscillator identifies Ehlers' Cybernetic Oscillator (CYOSC) indicator.
	CyberneticOscillator Identifier = 161

	// Reflex identifies Ehlers' Reflex (REFL) indicator.
	Reflex Identifier = 162

	// Trendflex identifies Ehlers' Trendflex (TRFL) indicator.
	Trendflex Identifier = 163

	// ProjectedMovingAverage identifies Ehlers' Projected Moving Average (PMA) indicator.
	ProjectedMovingAverage Identifier = 164

	// LaguerreFilter identifies Ehlers' Laguerre Filter (LGFIL) indicator.
	LaguerreFilter Identifier = 165

	// LaguerreOscillator identifies Ehlers' Laguerre Oscillator (LGOSC) indicator.
	LaguerreOscillator Identifier = 166

	// MovingAverageDifference identifies Ehlers' Moving Average Difference (MAD) indicator.
	MovingAverageDifference Identifier = 167

	// MovingAverageDifferenceHann identifies Ehlers' Moving Average Difference-Hann (MADH) indicator.
	MovingAverageDifferenceHann Identifier = 168

	// AutoCorrelationReversals identifies Ehlers' Autocorrelation Reversals (ACR) indicator.
	AutoCorrelationReversals Identifier = 169

	// CorrelationAngle identifies Ehlers' Correlation Angle (CORA) indicator.
	CorrelationAngle Identifier = 170

	// CorrelationTrend identifies Ehlers' Correlation Trend (CORT) indicator.
	CorrelationTrend Identifier = 171

	// VossPredictiveFilter identifies Ehlers' Voss Predictive Filter (VOSS) indicator.
	VossPredictiveFilter Identifier = 172

	// RecursiveMedianFilter identifies Ehlers' Recursive Median Filter (RMF) indicator.
	RecursiveMedianFilter Identifier = 173

	// MedianAverageAdaptiveFilter identifies Ehlers' Median-Average Adaptive Filter (MAAF) indicator.
	MedianAverageAdaptiveFilter Identifier = 174

	// AutoTuneFilter identifies Ehlers' AutoTune Filter (AUTF) indicator.
	AutoTuneFilter Identifier = 175

	// OneEuroFilter identifies Ehlers' One Euro Filter (OEF) indicator.
	OneEuroFilter Identifier = 176

	// SuperPassbandFilter identifies Ehlers' Super Passband Filter (SPBF) indicator.
	SuperPassbandFilter Identifier = 177

	// TruncatedBandpassFilter identifies Ehlers' Truncated Bandpass Filter (TBPF) indicator.
	TruncatedBandpassFilter Identifier = 178

	// JackAndJill identifies Ehlers' Jack and Jill (JNJ) indicator.
	JackAndJill Identifier = 179

	// QuotientTransform identifies Ehlers' Quotient Transform (QUOTR) indicator.
	QuotientTransform Identifier = 180

	// FourierSeriesAnalysis identifies Ehlers' Fourier Series Analysis (FSA) indicator.
	FourierSeriesAnalysis Identifier = 181

	// AmDetector identifies Ehlers' AM Detector (AMD) indicator.
	AmDetector Identifier = 182

	// FmDemodulator identifies Ehlers' FM Demodulator (FMD) indicator.
	FmDemodulator Identifier = 183

	// ReversionIndex identifies Ehlers' Reversion Index (REVI) indicator.
	ReversionIndex Identifier = 184

	// RelativeVigorIndex identifies Ehlers' Relative Vigor Index (RVI) indicator.
	RelativeVigorIndex Identifier = 185

	// ContinuationIndex identifies Ehlers' Continuation Index (CONI) indicator.
	ContinuationIndex Identifier = 186

	// EvenBetterSinewave identifies Ehlers' Even Better Sinewave (EBS) indicator.
	EvenBetterSinewave Identifier = 187

	// HilbertTransformerIndicator identifies Ehlers' Hilbert Transformer Indicator (HTI).
	HilbertTransformerIndicator Identifier = 188

	// MesaStochastic identifies Ehlers' MESA Stochastic (MESTO) indicator.
	MesaStochastic Identifier = 189

	// SwissArmyKnife identifies Ehlers' Swiss Army Knife (SAKN) indicator.
	SwissArmyKnife Identifier = 190

	// FisherAdaptiveRelativeStrengthIndex identifies Ehlers' FARSI indicator.
	FisherAdaptiveRelativeStrengthIndex Identifier = 191

	// FisherDeviationScaledOscillator identifies Ehlers' Fisher Deviation-Scaled Oscillator (FDSO).
	FisherDeviationScaledOscillator Identifier = 192

	// InverseFisherAdaptiveStochastic identifies Ehlers' IFAST indicator.
	InverseFisherAdaptiveStochastic Identifier = 193

	// InverseFisherCyberCycle identifies Ehlers' Inverse Fisher Cyber Cycle (IFCC).
	InverseFisherCyberCycle Identifier = 194

	// DirectionalMovementHann identifies Ehlers' Directional Movement Hann (DMH).
	DirectionalMovementHann Identifier = 195

	// RsiHann identifies Ehlers' RSI with Hann windowing (RSIH).
	RsiHann Identifier = 196

	// RsiNet identifies Ehlers' RSI with Noise Elimination Technology (RSIN).
	RsiNet Identifier = 197

	// RocketRsi identifies Ehlers' Rocket RSI (RORSI).
	RocketRsi Identifier = 198

	// MyRsi identifies Ehlers' My RSI (MYRSI).
	MyRsi Identifier = 199

	// ModifiedRelativeStrengthIndex identifies Ehlers' Modified Relative Strength Index (MODRSI).
	ModifiedRelativeStrengthIndex Identifier = 200

	// AdaptiveRelativeStrengthIndex identifies Ehlers' Adaptive Relative Strength Index (ADARSI).
	AdaptiveRelativeStrengthIndex Identifier = 201

	// AdaptiveSuperSmoother identifies Ehlers' Adaptive SuperSmoother (ADASUS).
	AdaptiveSuperSmoother Identifier = 202

	// AdaptiveStochastic identifies Ehlers' Adaptive Stochastic (ADASTO).
	AdaptiveStochastic Identifier = 203

	// AdaptiveBandPassIndicator identifies Ehlers’ Adaptive Band-Pass Indicator (ADABPI).
	AdaptiveBandPassIndicator Identifier = 204

	// AdaptiveCommodityChannelIndex identifies Ehlers' Adaptive Commodity Channel Index (ADACCI).
	AdaptiveCommodityChannelIndex Identifier = 205

	// SwamiCommodityChannelIndex identifies Ehlers' Swami Commodity Channel Index (SWACCI).
	SwamiCommodityChannelIndex Identifier = 206

	// SwamiRelativeStrengthIndex identifies Ehlers' Swami Relative Strength Index (SWARSI).
	SwamiRelativeStrengthIndex Identifier = 207

	// SwamiStochastic identifies Ehlers' Swami Stochastic (SWASTO).
	SwamiStochastic Identifier = 208

	// SwamiAroon identifies Ehlers' Swami Aroon (SWAARO).
	SwamiAroon Identifier = 209

	// SwamiConvolution identifies Ehlers' Swami Convolution (SWACON).
	SwamiConvolution Identifier = 210

	// SwamiMarketMode identifies Ehlers' Swami Market Mode (SWAMAM).
	SwamiMarketMode Identifier = 211

	// SwamiSwingWave identifies Ehlers' Swami Swing Wave (SWASW).
	SwamiSwingWave Identifier = 212

	// ReverseEma identifies Ehlers' Reverse EMA (REEMA).
	ReverseEma Identifier = 213

	// ── joseph granville ───────────────────────────────────────────────────

	// OnBalanceVolume identifies the Joseph Granville On-Balance Volume (OBV) indicator.
	OnBalanceVolume Identifier = iota - 74

	// ── larry williams ─────────────────────────────────────────────────────

	// UltimateOscillator identifies the Larry Williams Ultimate Oscillator (ULTOSC) indicator.
	UltimateOscillator

	// WilliamsPercentR identifies the Larry Williams Williams %R (WILL%R) indicator.
	WilliamsPercentR

	// ── lars von thienen ──
	// BartelsPeriodicityScore identifies bartels-periodicity-score.
	BartelsPeriodicityScore Identifier = 121
	// CompleteCycleScanner identifies complete-cycle-scanner.
	CompleteCycleScanner Identifier = 122
	// CompositeCycle identifies composite-cycle.
	CompositeCycle Identifier = 123
	// CyclePhaseScore identifies cycle-phase-score.
	CyclePhaseScore Identifier = 124
	// CyclePolarity identifies cycle-polarity.
	CyclePolarity Identifier = 125
	// CycleStrength identifies cycle-strength.
	CycleStrength Identifier = 126
	// CycleSwingMomentum identifies cycle-swing-momentum.
	CycleSwingMomentum Identifier = 127
	// CyclicSmoothedRelativeStrengthIndex identifies cyclic-smoothed-relative-strength-index.
	CyclicSmoothedRelativeStrengthIndex Identifier = 128
	// DetrendedRhythmOscillators identifies detrended-rhythm-oscillators.
	DetrendedRhythmOscillators Identifier = 129
	// DominantMarketVibration identifies dominant-market-vibration.
	DominantMarketVibration Identifier = 130
	// DynamicCycleExplorer identifies dynamic-cycle-explorer.
	DynamicCycleExplorer Identifier = 131
	// GoertzelCycleSpectrum identifies goertzel-cycle-spectrum.
	GoertzelCycleSpectrum Identifier = 132
	// HodrickPrescottSmoothingAndDetrending identifies hodrick-prescott-smoothing-and-detrending.
	HodrickPrescottSmoothingAndDetrending Identifier = 133
	// MetonicRelativeStrengthIndex identifies metonic-relative-strength-index.
	MetonicRelativeStrengthIndex Identifier = 134
	// MetonicSentimentIndex identifies metonic-sentiment-index.
	MetonicSentimentIndex Identifier = 135
	// MetonicWilliamsPercentR identifies metonic-williams-percent-r.
	MetonicWilliamsPercentR Identifier = 136
	// PhasingOscillator identifies phasing-oscillator.
	PhasingOscillator Identifier = 137
	// LarsVonThienenZeroLagExponentialMovingAverage identifies zero-lag-exponential-moving-average.
	LarsVonThienenZeroLagExponentialMovingAverage Identifier = 138

	// ── manfred durschner ──────────────────────────────────────────────────

	// NewMovingAverage identifies the New Moving Average (NMA) indicator by Dürschner.
	NewMovingAverage Identifier = iota - 92

	// ── marc chaikin ───────────────────────────────────────────────────────

	// AdvanceDecline identifies the Marc Chaikin Advance-Decline (AD) indicator.
	AdvanceDecline

	// AdvanceDeclineOscillator identifies the Marc Chaikin Advance-Decline Oscillator (ADOSC) indicator.
	AdvanceDeclineOscillator

	// ── mark jurik ─────────────────────────────────────────────────────────

	// JurikAdaptiveRelativeTrendStrengthIndex identifies the Jurik Adaptive Relative Trend Strength Index (JARSX) indicator.
	JurikAdaptiveRelativeTrendStrengthIndex

	// JurikAdaptiveZeroLagVelocity identifies the Jurik Adaptive Zero Lag Velocity (JAVEL) indicator.
	JurikAdaptiveZeroLagVelocity

	// JurikCommodityChannelIndex identifies the Jurik Commodity Channel Index (JCCX) indicator.
	JurikCommodityChannelIndex

	// JurikCompositeFractalBehaviorIndex identifies the Jurik Composite Fractal Behavior Index (CFB) indicator.
	JurikCompositeFractalBehaviorIndex

	// JurikDirectionalMovementIndex identifies the Jurik Directional Movement Index (DMX) indicator.
	JurikDirectionalMovementIndex

	// JurikFractalAdaptiveZeroLagVelocity identifies the Jurik Fractal Adaptive Zero Lag Velocity (JVELCFB) indicator.
	JurikFractalAdaptiveZeroLagVelocity

	// JurikMovingAverage identifies the Jurik Moving Average (JMA) indicator.
	JurikMovingAverage

	// JurikRelativeTrendStrengthIndex identifies the Jurik Relative Trend Strength Index (RSX) indicator.
	JurikRelativeTrendStrengthIndex

	// JurikTurningPointOscillator identifies the Jurik Turning Point Oscillator (JTPO) indicator.
	JurikTurningPointOscillator

	// JurikWaveletSampler identifies the Jurik Wavelet Sampler (WAV) indicator.
	JurikWaveletSampler

	// JurikZeroLagVelocity identifies the Jurik Zero Lag Velocity (VEL) indicator.
	JurikZeroLagVelocity

	// ── patrick mulloy ─────────────────────────────────────────────────────

	// DoubleExponentialMovingAverage identifies the Double Exponential Moving Average (DEMA) indicator.
	DoubleExponentialMovingAverage

	// TripleExponentialMovingAverage identifies the Triple Exponential Moving Average (TEMA) indicator.
	TripleExponentialMovingAverage

	// ── perry kaufman ──────────────────────────────────────────────────────

	// KaufmanAdaptiveMovingAverage identifies the Kaufman Adaptive Moving Average (KAMA) indicator.
	KaufmanAdaptiveMovingAverage

	// ── tim tillson ────────────────────────────────────────────────────────

	// T2ExponentialMovingAverage identifies the T2 Exponential Moving Average (T2) indicator.
	T2ExponentialMovingAverage

	// T3ExponentialMovingAverage identifies the T3 Exponential Moving Average (T3) indicator.
	T3ExponentialMovingAverage

	// ── tushar chande ──────────────────────────────────────────────────────

	// Aroon identifies the Tushar Chande Aroon (AROON) indicator.
	Aroon

	// ChandeMomentumOscillator identifies the Chande Momentum Oscillator (CMO) indicator.
	ChandeMomentumOscillator

	// StochasticRelativeStrengthIndex identifies the Tushar Chande Stochastic RSI (STOCHRSI) indicator.
	StochasticRelativeStrengthIndex

	// ── vladimir kravchuk ──────────────────────────────────────────────────

	// AdaptiveTrendAndCycleFilter identifies the Vladimir Kravchuk Adaptive Trend & Cycle Filter (ATCF)
	// suite, exposing FATL, SATL, RFTL, RSTL, RBCI FIR-filter outputs together with the derived
	// FTLM, STLM, and PCCI composites.
	AdaptiveTrendAndCycleFilter

	// ── welles wilder ──────────────────────────────────────────────────────

	// AverageDirectionalMovementIndex identifies the Welles Wilder Average Directional Movement Index (ADX) indicator.
	AverageDirectionalMovementIndex

	// AverageDirectionalMovementIndexRating identifies the Welles Wilder Average Directional Movement Index Rating (ADXR) indicator.
	AverageDirectionalMovementIndexRating

	// AverageTrueRange identifies the Welles Wilder Average True Range (ATR) indicator.
	AverageTrueRange

	// DirectionalIndicatorMinus identifies the Welles Wilder Directional Indicator Minus (-DI) indicator.
	DirectionalIndicatorMinus

	// DirectionalIndicatorPlus identifies the Welles Wilder Directional Indicator Plus (+DI) indicator.
	DirectionalIndicatorPlus

	// DirectionalMovementIndex identifies the Welles Wilder Directional Movement Index (DX) indicator.
	DirectionalMovementIndex

	// DirectionalMovementMinus identifies the Welles Wilder Directional Movement Minus (-DM) indicator.
	DirectionalMovementMinus

	// DirectionalMovementPlus identifies the Welles Wilder Directional Movement Plus (+DM) indicator.
	DirectionalMovementPlus

	// NormalizedAverageTrueRange identifies the Welles Wilder Normalized Average True Range (NATR) indicator.
	NormalizedAverageTrueRange

	// ParabolicStopAndReverse identifies the Welles Wilder Parabolic Stop And Reverse (SAR) indicator.
	ParabolicStopAndReverse

	// RelativeStrengthIndex identifies the Relative Strength Index (RSI) indicator.
	RelativeStrengthIndex

	// TrueRange identifies the Welles Wilder True Range (TR) indicator.
	TrueRange

	// ── custom ────────────────────────────────────────────────────────────

	// GoertzelSpectrum identifies the Goertzel power spectrum (GOERTZEL) indicator.
	GoertzelSpectrum

	// MaximumEntropySpectrum identifies the Maximum Entropy Spectrum (MESPECT) indicator, a
	// heat-map of cyclic activity estimated via Burg's maximum-entropy auto-regressive method.
	MaximumEntropySpectrum

	// ── jean-philippe poton ───────────────────────────────────────────────

	// FractalDimensionIndex identifies the Fractal Dimension Index (FDI) indicator.
	FractalDimensionIndex

	// FractalGraphDimensionIndex identifies the Fractal Graph Dimension Index (FGDI) indicator.
	FractalGraphDimensionIndex

	// FractalAdaptiveSimpleMovingAverage identifies the Fractal Adaptive Simple Moving Average (FRASMA) indicator.
	FractalAdaptiveSimpleMovingAverage

	// FractalAdaptiveSimpleMovingAverage2 identifies the Fractal Adaptive Simple Moving Average 2 (FRASMA2) indicator.
	FractalAdaptiveSimpleMovingAverage2

	// RescaledFractalAdaptiveSimpleMovingAverage identifies the RS Fractal Adaptive Simple Moving Average (RSFRASMA) indicator.
	RescaledFractalAdaptiveSimpleMovingAverage

	// FractalBands identifies the Fractal Bands (FBAN) indicator.
	FractalBands

	// FractalBandsHybrideAdaptive identifies the Fractal Bands Hybride Adaptive (FBANHA) indicator.
	FractalBandsHybrideAdaptive

	// FractionalBands identifies the Fractional Bands (FCTBAN) indicator.
	FractionalBands

	// HurstDifference identifies the Hurst Difference (HURDIF) indicator.
	HurstDifference

	// ── doug schaff ───────────────────────────────────────────────────────

	// SchaffTrendCycle identifies the Doug Schaff Schaff Trend Cycle (STC) indicator.
	SchaffTrendCycle

	// ── don mak ───────────────────────────────────────────────────────────

	// AdaptiveExponentialMovingAverage identifies the Don Mak Adaptive Exponential Moving Average (AEMA) indicator.
	AdaptiveExponentialMovingAverage

	// InstantaneousSineWavePeriod identifies the Don Mak Instantaneous Sine Wave Period (ISWP) indicator.
	InstantaneousSineWavePeriod

	// PolynomialFitDerivative identifies the Don Mak Polynomial Fit Derivative (PFD) indicator.
	PolynomialFitDerivative

	// MexicanHatWavelet identifies the Don Mak Mexican Hat Wavelet (MHW) indicator.
	MexicanHatWavelet

	// SincWaveletBandpass identifies the Don Mak Sinc Wavelet Band-Pass (SWB) indicator.
	SincWaveletBandpass

	// ModifiedExponentialMovingAverage identifies the Don Mak Modified Exponential Moving Average (MEMA) indicator.
	ModifiedExponentialMovingAverage

	// VelocityCorrectedExponentialMovingAverage identifies the Don Mak Velocity-Corrected Exponential Moving Average (VCEMA) indicator.
	VelocityCorrectedExponentialMovingAverage

	// PolynomialForecast identifies the Don Mak Polynomial Forecast (POF) indicator.
	PolynomialForecast

	// ParabolicVertex identifies the Don Mak Parabolic Vertex (PVTX) indicator.
	ParabolicVertex

	// CubicVertex identifies the Don Mak Cubic Vertex (CVTX) indicator.
	CubicVertex

	// ── raymond lee ───────────────────────────────────────────────────────

	// QuantumPriceLevels identifies the Raymond Lee Quantum Price Levels (QPL) indicator.
	QuantumPriceLevels

	// ── zurab silagadze ───────────────────────────────────────────────────

	// MovingMiniMax identifies the Zurab Silagadze Moving Mini-Max (MMM) indicator.
	MovingMiniMax

	// ── william blau ───────────────────────────────────────────────────────

	// TrueStrengthIndex identifies the William Blau True Strength Index (TSI) indicator.
	TrueStrengthIndex

	// ErgodicOscillator identifies the William Blau Ergodic Oscillator (ERGODIC) indicator.
	ErgodicOscillator

	// MeanDeviationIndex identifies the William Blau Mean Deviation Index (MDI) indicator.
	MeanDeviationIndex

	// MacdIndex identifies the William Blau MACD Index (MACDI) indicator.
	MacdIndex

	// DoubleSmoothedMomenta identifies the William Blau Double-Smoothed Momenta (DM) indicator.
	DoubleSmoothedMomenta

	// CandlestickMomentumIndex identifies the William Blau Candlestick Momentum Index (CMI) indicator.
	CandlestickMomentumIndex

	// CandlestickStrengthIndex identifies the William Blau Candlestick Strength Index (CSI) indicator.
	CandlestickStrengthIndex

	// StochasticMomentumIndex identifies the William Blau Stochastic Momentum Index (SMI) indicator.
	StochasticMomentumIndex

	// DoubleSmoothedStochastic identifies the William Blau Double Smoothed Stochastic (DSS) indicator.
	DoubleSmoothedStochastic

	// DirectionalTrendIndex identifies the William Blau Directional Trend Index (DTI) indicator.
	DirectionalTrendIndex

	// TickVolumeIndicator identifies the William Blau Tick Volume Indicator (TVI) indicator.
	TickVolumeIndicator

	// SlopeDivergenceTsiFilter identifies the William Blau Slope Divergence TSI Filter (SDTSI) indicator.
	SlopeDivergenceTsiFilter

	// AdxTypeFilter identifies the William Blau ADX-Type Filter (ATF) indicator.
	AdxTypeFilter

	// NonambiguousTrendFilter identifies the William Blau Nonambiguous Trend Filter (NTF) indicator.
	NonambiguousTrendFilter

	last Identifier = 214
)

const (
	unknown = "unknown"

	// ── common ────────────────────────────────────────────────────────────
	absolutePriceOscillator        = "absolutePriceOscillator"
	exponentialMovingAverage       = "exponentialMovingAverage"
	linearRegression               = "linearRegression"
	momentum                       = "momentum"
	pearsonsCorrelationCoefficient = "pearsonsCorrelationCoefficient"
	rateOfChange                   = "rateOfChange"
	rateOfChangePercent            = "rateOfChangePercent"
	rateOfChangeRatio              = "rateOfChangeRatio"
	simpleMovingAverage            = "simpleMovingAverage"
	standardDeviation              = "standardDeviation"
	triangularMovingAverage        = "triangularMovingAverage"
	variance                       = "variance"
	weightedMovingAverage          = "weightedMovingAverage"

	// ── arnaud legoux ──────────────────────────────────────────────────────
	arnaudLegouxMovingAverage = "arnaudLegouxMovingAverage"

	// ── donald lambert ─────────────────────────────────────────────────────
	commodityChannelIndex = "commodityChannelIndex"

	// ── gene quong ─────────────────────────────────────────────────────────
	moneyFlowIndex = "moneyFlowIndex"

	// ── george lane ────────────────────────────────────────────────────────
	stochastic = "stochastic"

	// ── gerald appel ───────────────────────────────────────────────────────
	movingAverageConvergenceDivergence = "movingAverageConvergenceDivergence"
	percentagePriceOscillator          = "percentagePriceOscillator"

	// ── igor livshin ───────────────────────────────────────────────────────
	balanceOfPower = "balanceOfPower"

	// ── jack hutson ────────────────────────────────────────────────────────
	tripleExponentialMovingAverageOscillator = "tripleExponentialMovingAverageOscillator"

	// ── john bollinger ─────────────────────────────────────────────────────
	bollingerBands      = "bollingerBands"
	bollingerBandsTrend = "bollingerBandsTrend"

	// ── john ehlers ────────────────────────────────────────────────────────
	autoCorrelationIndicator                       = "autoCorrelationIndicator"
	autoCorrelationPeriodogram                     = "autoCorrelationPeriodogram"
	centerOfGravityOscillator                      = "centerOfGravityOscillator"
	combBandPassSpectrum                           = "combBandPassSpectrum"
	coronaSignalToNoiseRatio                       = "coronaSignalToNoiseRatio"
	coronaSpectrum                                 = "coronaSpectrum"
	coronaSwingPosition                            = "coronaSwingPosition"
	coronaTrendVigor                               = "coronaTrendVigor"
	cyberCycle                                     = "cyberCycle"
	discreteFourierTransformSpectrum               = "discreteFourierTransformSpectrum"
	dominantCycle                                  = "dominantCycle"
	fractalAdaptiveMovingAverage                   = "fractalAdaptiveMovingAverage"
	hilbertTransformerInstantaneousTrendLine       = "hilbertTransformerInstantaneousTrendLine"
	instantaneousTrendLine                         = "instantaneousTrendLine"
	mesaAdaptiveMovingAverage                      = "mesaAdaptiveMovingAverage"
	roofingFilter                                  = "roofingFilter"
	sineWave                                       = "sineWave"
	superSmoother                                  = "superSmoother"
	trendCycleMode                                 = "trendCycleMode"
	zeroLagErrorCorrectingExponentialMovingAverage = "zeroLagErrorCorrectingExponentialMovingAverage"
	zeroLagExponentialMovingAverage                = "zeroLagExponentialMovingAverage"
	transformedDiscreteFourierTransformSpectrum    = "transformedDiscreteFourierTransformSpectrum"
	autoCorrelationHeatmap                         = "autoCorrelationHeatmap"
	roofedAutoCorrelationHeatmap                   = "roofedAutoCorrelationHeatmap"
	filterBankSpectrum                             = "filterBankSpectrum"
	griffithsSpectrum                              = "griffithsSpectrum"
	griffithsDominantCycle                         = "griffithsDominantCycle"
	griffithsPredictor                             = "griffithsPredictor"
	bandPassIndicator                              = "bandPassIndicator"
	decycler                                       = "decycler"
	decyclerOscillator                             = "decyclerOscillator"
	hurstCoefficient                               = "hurstCoefficient"
	empiricalModeDecomposition                     = "empiricalModeDecomposition"
	deviationScaledMovingAverage                   = "deviationScaledMovingAverage"
	deviationScaledOscillator                      = "deviationScaledOscillator"
	ultimateSmoother                               = "ultimateSmoother"
	ultimateOscillatorEhlers                       = "ultimateOscillatorEhlers"
	ultimateBands                                  = "ultimateBands"
	ultimateChannel                                = "ultimateChannel"
	ultimateStrengthIndex                          = "ultimateStrengthIndex"
	universalOscillator                            = "universalOscillator"
	syntheticOscillator                            = "syntheticOscillator"
	elegantOscillator                              = "elegantOscillator"
	cyberneticOscillator                           = "cyberneticOscillator"
	reflex                                         = "reflex"
	trendflex                                      = "trendflex"
	projectedMovingAverage                         = "projectedMovingAverage"
	laguerreFilter                                 = "laguerreFilter"
	laguerreOscillator                             = "laguerreOscillator"
	movingAverageDifference                        = "movingAverageDifference"
	movingAverageDifferenceHann                    = "movingAverageDifferenceHann"
	autoCorrelationReversals                       = "autoCorrelationReversals"
	correlationAngle                               = "correlationAngle"
	correlationTrend                               = "correlationTrend"
	vossPredictiveFilter                           = "vossPredictiveFilter"
	recursiveMedianFilter                          = "recursiveMedianFilter"
	medianAverageAdaptiveFilter                    = "medianAverageAdaptiveFilter"
	autoTuneFilter                                 = "autoTuneFilter"
	oneEuroFilter                                  = "oneEuroFilter"
	superPassbandFilter                            = "superPassbandFilter"
	truncatedBandpassFilter                        = "truncatedBandpassFilter"
	jackAndJill                                    = "jackAndJill"
	quotientTransform                              = "quotientTransform"
	fourierSeriesAnalysis                          = "fourierSeriesAnalysis"
	amDetector                                     = "amDetector"
	fmDemodulator                                  = "fmDemodulator"
	reversionIndex                                 = "reversionIndex"
	relativeVigorIndex                             = "relativeVigorIndex"
	continuationIndex                              = "continuationIndex"
	evenBetterSinewave                             = "evenBetterSinewave"
	hilbertTransformerIndicator                    = "hilbertTransformerIndicator"
	mesaStochastic                                 = "mesaStochastic"
	swissArmyKnife                                 = "swissArmyKnife"
	fisherAdaptiveRelativeStrengthIndex            = "fisherAdaptiveRelativeStrengthIndex"
	fisherDeviationScaledOscillator                = "fisherDeviationScaledOscillator"
	inverseFisherAdaptiveStochastic                = "inverseFisherAdaptiveStochastic"
	inverseFisherCyberCycle                        = "inverseFisherCyberCycle"
	directionalMovementHann                        = "directionalMovementHann"
	rsiHann                                        = "rsiHann"
	rsiNet                                         = "rsiNet"
	rocketRsi                                      = "rocketRsi"
	myRsi                                          = "myRsi"
	modifiedRelativeStrengthIndex                  = "modifiedRelativeStrengthIndex"
	adaptiveRelativeStrengthIndex                  = "adaptiveRelativeStrengthIndex"
	adaptiveSuperSmoother                          = "adaptiveSuperSmoother"
	adaptiveStochastic                             = "adaptiveStochastic"
	adaptiveBandPassIndicator                      = "adaptiveBandPassIndicator"
	adaptiveCommodityChannelIndex                  = "adaptiveCommodityChannelIndex"
	swamiCommodityChannelIndex                     = "swamiCommodityChannelIndex"
	swamiRelativeStrengthIndex                     = "swamiRelativeStrengthIndex"

	swamiStochastic  = "swamiStochastic"
	swamiAroon       = "swamiAroon"
	swamiConvolution = "swamiConvolution"
	swamiMarketMode  = "swamiMarketMode"
	swamiSwingWave   = "swamiSwingWave"
	reverseEma       = "reverseEma"

	// ── joseph granville ───────────────────────────────────────────────────
	onBalanceVolume = "onBalanceVolume"

	// ── larry williams ─────────────────────────────────────────────────────
	ultimateOscillator = "ultimateOscillator"
	williamsPercentR   = "williamsPercentR"

	// ── manfred durschner ──────────────────────────────────────────────────
	newMovingAverage = "newMovingAverage"

	// ── marc chaikin ───────────────────────────────────────────────────────
	advanceDecline           = "advanceDecline"
	advanceDeclineOscillator = "advanceDeclineOscillator"

	// ── mark jurik ─────────────────────────────────────────────────────────
	jurikAdaptiveRelativeTrendStrengthIndex = "jurikAdaptiveRelativeTrendStrengthIndex"
	jurikAdaptiveZeroLagVelocity            = "jurikAdaptiveZeroLagVelocity"
	jurikCommodityChannelIndex              = "jurikCommodityChannelIndex"
	jurikCompositeFractalBehaviorIndex      = "jurikCompositeFractalBehaviorIndex"
	jurikDirectionalMovementIndex           = "jurikDirectionalMovementIndex"
	jurikFractalAdaptiveZeroLagVelocity     = "jurikFractalAdaptiveZeroLagVelocity"
	jurikMovingAverage                      = "jurikMovingAverage"
	jurikRelativeTrendStrengthIndex         = "jurikRelativeTrendStrengthIndex"
	jurikTurningPointOscillator             = "jurikTurningPointOscillator"
	jurikWaveletSampler                     = "jurikWaveletSampler"
	jurikZeroLagVelocity                    = "jurikZeroLagVelocity"

	// ── patrick mulloy ─────────────────────────────────────────────────────
	doubleExponentialMovingAverage = "doubleExponentialMovingAverage"
	tripleExponentialMovingAverage = "tripleExponentialMovingAverage"

	// ── perry kaufman ──────────────────────────────────────────────────────
	kaufmanAdaptiveMovingAverage = "kaufmanAdaptiveMovingAverage"

	// ── tim tillson ────────────────────────────────────────────────────────
	t2ExponentialMovingAverage = "t2ExponentialMovingAverage"
	t3ExponentialMovingAverage = "t3ExponentialMovingAverage"

	// ── tushar chande ──────────────────────────────────────────────────────
	aroon                           = "aroon"
	chandeMomentumOscillator        = "chandeMomentumOscillator"
	stochasticRelativeStrengthIndex = "stochasticRelativeStrengthIndex"

	// ── vladimir kravchuk ──────────────────────────────────────────────────
	adaptiveTrendAndCycleFilter = "adaptiveTrendAndCycleFilter"

	// ── welles wilder ──────────────────────────────────────────────────────
	averageDirectionalMovementIndex       = "averageDirectionalMovementIndex"
	averageDirectionalMovementIndexRating = "averageDirectionalMovementIndexRating"
	averageTrueRange                      = "averageTrueRange"
	directionalIndicatorMinus             = "directionalIndicatorMinus"
	directionalIndicatorPlus              = "directionalIndicatorPlus"
	directionalMovementIndex              = "directionalMovementIndex"
	directionalMovementMinus              = "directionalMovementMinus"
	directionalMovementPlus               = "directionalMovementPlus"
	normalizedAverageTrueRange            = "normalizedAverageTrueRange"
	parabolicStopAndReverse               = "parabolicStopAndReverse"
	relativeStrengthIndex                 = "relativeStrengthIndex"
	trueRange                             = "trueRange"

	// ── custom ────────────────────────────────────────────────────────────
	goertzelSpectrum       = "goertzelSpectrum"
	maximumEntropySpectrum = "maximumEntropySpectrum"

	// ── jean-philippe poton ───────────────────────────────────────────────
	fractalDimensionIndex                      = "fractalDimensionIndex"
	fractalGraphDimensionIndex                 = "fractalGraphDimensionIndex"
	fractalAdaptiveSimpleMovingAverage         = "fractalAdaptiveSimpleMovingAverage"
	fractalAdaptiveSimpleMovingAverage2        = "fractalAdaptiveSimpleMovingAverage2"
	rescaledFractalAdaptiveSimpleMovingAverage = "rescaledFractalAdaptiveSimpleMovingAverage"
	fractalBands                               = "fractalBands"
	fractalBandsHybrideAdaptive                = "fractalBandsHybrideAdaptive"
	fractionalBands                            = "fractionalBands"
	hurstDifference                            = "hurstDifference"

	// ── doug schaff ───────────────────────────────────────────────────────
	schaffTrendCycle = "schaffTrendCycle"

	// ── don mak ───────────────────────────────────────────────────────────
	adaptiveExponentialMovingAverage              = "adaptiveExponentialMovingAverage"
	instantaneousSineWavePeriod                   = "instantaneousSineWavePeriod"
	polynomialFitDerivative                       = "polynomialFitDerivative"
	mexicanHatWavelet                             = "mexicanHatWavelet"
	sincWaveletBandpass                           = "sincWaveletBandpass"
	modifiedExponentialMovingAverage              = "modifiedExponentialMovingAverage"
	velocityCorrectedExponentialMovingAverage     = "velocityCorrectedExponentialMovingAverage"
	polynomialForecast                            = "polynomialForecast"
	parabolicVertex                               = "parabolicVertex"
	cubicVertex                                   = "cubicVertex"
	quantumPriceLevels                            = "quantumPriceLevels"
	movingMiniMax                                 = "movingMiniMax"
	trueStrengthIndex                             = "trueStrengthIndex"
	ergodicOscillator                             = "ergodicOscillator"
	meanDeviationIndex                            = "meanDeviationIndex"
	macdIndex                                     = "macdIndex"
	doubleSmoothedMomenta                         = "doubleSmoothedMomenta"
	candlestickMomentumIndex                      = "candlestickMomentumIndex"
	candlestickStrengthIndex                      = "candlestickStrengthIndex"
	stochasticMomentumIndex                       = "stochasticMomentumIndex"
	doubleSmoothedStochastic                      = "doubleSmoothedStochastic"
	directionalTrendIndex                         = "directionalTrendIndex"
	tickVolumeIndicator                           = "tickVolumeIndicator"
	slopeDivergenceTsiFilter                      = "slopeDivergenceTsiFilter"
	adxTypeFilter                                 = "adxTypeFilter"
	nonambiguousTrendFilter                       = "nonambiguousTrendFilter"
	bartelsPeriodicityScore                       = "bartelsPeriodicityScore"
	completeCycleScanner                          = "completeCycleScanner"
	compositeCycle                                = "compositeCycle"
	cyclePhaseScore                               = "cyclePhaseScore"
	cyclePolarity                                 = "cyclePolarity"
	cycleStrength                                 = "cycleStrength"
	cycleSwingMomentum                            = "cycleSwingMomentum"
	cyclicSmoothedRelativeStrengthIndex           = "cyclicSmoothedRelativeStrengthIndex"
	detrendedRhythmOscillators                    = "detrendedRhythmOscillators"
	dominantMarketVibration                       = "dominantMarketVibration"
	dynamicCycleExplorer                          = "dynamicCycleExplorer"
	goertzelCycleSpectrum                         = "goertzelCycleSpectrum"
	hodrickPrescottSmoothingAndDetrending         = "hodrickPrescottSmoothingAndDetrending"
	metonicRelativeStrengthIndex                  = "metonicRelativeStrengthIndex"
	metonicSentimentIndex                         = "metonicSentimentIndex"
	metonicWilliamsPercentR                       = "metonicWilliamsPercentR"
	phasingOscillator                             = "phasingOscillator"
	larsVonThienenZeroLagExponentialMovingAverage = "larsVonThienenZeroLagExponentialMovingAverage"
)

// String implements the Stringer interface.
//
//nolint:exhaustive,cyclop,funlen
func (i Identifier) String() string {
	switch i {
	// ── common ────────────────────────────────────────────────────────────
	case AbsolutePriceOscillator:
		return absolutePriceOscillator
	case ExponentialMovingAverage:
		return exponentialMovingAverage
	case LinearRegression:
		return linearRegression
	case Momentum:
		return momentum
	case PearsonsCorrelationCoefficient:
		return pearsonsCorrelationCoefficient
	case RateOfChange:
		return rateOfChange
	case RateOfChangePercent:
		return rateOfChangePercent
	case RateOfChangeRatio:
		return rateOfChangeRatio
	case SimpleMovingAverage:
		return simpleMovingAverage
	case StandardDeviation:
		return standardDeviation
	case TriangularMovingAverage:
		return triangularMovingAverage
	case Variance:
		return variance
	case WeightedMovingAverage:
		return weightedMovingAverage
	// ── arnaud legoux ──────────────────────────────────────────────────────
	case ArnaudLegouxMovingAverage:
		return arnaudLegouxMovingAverage
	// ── donald lambert ─────────────────────────────────────────────────────
	case CommodityChannelIndex:
		return commodityChannelIndex
	// ── gene quong ─────────────────────────────────────────────────────────
	case MoneyFlowIndex:
		return moneyFlowIndex
	// ── george lane ────────────────────────────────────────────────────────
	case Stochastic:
		return stochastic
	// ── gerald appel ───────────────────────────────────────────────────────
	case MovingAverageConvergenceDivergence:
		return movingAverageConvergenceDivergence
	case PercentagePriceOscillator:
		return percentagePriceOscillator
	// ── igor livshin ───────────────────────────────────────────────────────
	case BalanceOfPower:
		return balanceOfPower
	// ── jack hutson ────────────────────────────────────────────────────────
	case TripleExponentialMovingAverageOscillator:
		return tripleExponentialMovingAverageOscillator
	// ── john bollinger ─────────────────────────────────────────────────────
	case BollingerBands:
		return bollingerBands
	case BollingerBandsTrend:
		return bollingerBandsTrend
	// ── john ehlers ────────────────────────────────────────────────────────
	case AutoCorrelationIndicator:
		return autoCorrelationIndicator
	case AutoCorrelationPeriodogram:
		return autoCorrelationPeriodogram
	case CenterOfGravityOscillator:
		return centerOfGravityOscillator
	case CombBandPassSpectrum:
		return combBandPassSpectrum
	case CoronaSignalToNoiseRatio:
		return coronaSignalToNoiseRatio
	case CoronaSpectrum:
		return coronaSpectrum
	case CoronaSwingPosition:
		return coronaSwingPosition
	case CoronaTrendVigor:
		return coronaTrendVigor
	case CyberCycle:
		return cyberCycle
	case DiscreteFourierTransformSpectrum:
		return discreteFourierTransformSpectrum
	case DominantCycle:
		return dominantCycle
	case FractalAdaptiveMovingAverage:
		return fractalAdaptiveMovingAverage
	case HilbertTransformerInstantaneousTrendLine:
		return hilbertTransformerInstantaneousTrendLine
	case InstantaneousTrendLine:
		return instantaneousTrendLine
	case MesaAdaptiveMovingAverage:
		return mesaAdaptiveMovingAverage
	case RoofingFilter:
		return roofingFilter
	case SineWave:
		return sineWave
	case SuperSmoother:
		return superSmoother
	case TrendCycleMode:
		return trendCycleMode
	case ZeroLagErrorCorrectingExponentialMovingAverage:
		return zeroLagErrorCorrectingExponentialMovingAverage
	case ZeroLagExponentialMovingAverage:
		return zeroLagExponentialMovingAverage
	case TransformedDiscreteFourierTransformSpectrum:
		return transformedDiscreteFourierTransformSpectrum
	case AutoCorrelationHeatmap:
		return autoCorrelationHeatmap
	case RoofedAutoCorrelationHeatmap:
		return roofedAutoCorrelationHeatmap
	case FilterBankSpectrum:
		return filterBankSpectrum
	case GriffithsSpectrum:
		return griffithsSpectrum
	case GriffithsDominantCycle:
		return griffithsDominantCycle
	case GriffithsPredictor:
		return griffithsPredictor
	case BandPassIndicator:
		return bandPassIndicator
	case Decycler:
		return decycler
	case DecyclerOscillator:
		return decyclerOscillator
	case HurstCoefficient:
		return hurstCoefficient
	case EmpiricalModeDecomposition:
		return empiricalModeDecomposition
	case DeviationScaledMovingAverage:
		return deviationScaledMovingAverage
	case DeviationScaledOscillator:
		return deviationScaledOscillator
	case UltimateSmoother:
		return ultimateSmoother
	case UltimateOscillatorEhlers:
		return ultimateOscillatorEhlers
	case UltimateBands:
		return ultimateBands
	case UltimateChannel:
		return ultimateChannel
	case UltimateStrengthIndex:
		return ultimateStrengthIndex
	case UniversalOscillator:
		return universalOscillator
	case SyntheticOscillator:
		return syntheticOscillator
	case ElegantOscillator:
		return elegantOscillator
	case CyberneticOscillator:
		return cyberneticOscillator
	case Reflex:
		return reflex
	case Trendflex:
		return trendflex
	case ProjectedMovingAverage:
		return projectedMovingAverage
	case LaguerreFilter:
		return laguerreFilter
	case LaguerreOscillator:
		return laguerreOscillator
	case MovingAverageDifference:
		return movingAverageDifference
	case MovingAverageDifferenceHann:
		return movingAverageDifferenceHann
	case AutoCorrelationReversals:
		return autoCorrelationReversals
	case CorrelationAngle:
		return correlationAngle
	case CorrelationTrend:
		return correlationTrend
	case VossPredictiveFilter:
		return vossPredictiveFilter
	case RecursiveMedianFilter:
		return recursiveMedianFilter
	case MedianAverageAdaptiveFilter:
		return medianAverageAdaptiveFilter
	case AutoTuneFilter:
		return autoTuneFilter
	case OneEuroFilter:
		return oneEuroFilter
	case SuperPassbandFilter:
		return superPassbandFilter
	case TruncatedBandpassFilter:
		return truncatedBandpassFilter
	case JackAndJill:
		return jackAndJill
	case QuotientTransform:
		return quotientTransform
	case FourierSeriesAnalysis:
		return fourierSeriesAnalysis
	case AmDetector:
		return amDetector
	case FmDemodulator:
		return fmDemodulator
	case ReversionIndex:
		return reversionIndex
	case RelativeVigorIndex:
		return relativeVigorIndex
	case ContinuationIndex:
		return continuationIndex
	case EvenBetterSinewave:
		return evenBetterSinewave
	case HilbertTransformerIndicator:
		return hilbertTransformerIndicator
	case MesaStochastic:
		return mesaStochastic
	case SwissArmyKnife:
		return swissArmyKnife
	case FisherAdaptiveRelativeStrengthIndex:
		return fisherAdaptiveRelativeStrengthIndex
	case FisherDeviationScaledOscillator:
		return fisherDeviationScaledOscillator
	case InverseFisherAdaptiveStochastic:
		return inverseFisherAdaptiveStochastic
	case InverseFisherCyberCycle:
		return inverseFisherCyberCycle
	case DirectionalMovementHann:
		return directionalMovementHann
	case RsiHann:
		return rsiHann
	case RsiNet:
		return rsiNet
	case RocketRsi:
		return rocketRsi
	case MyRsi:
		return myRsi
	case ModifiedRelativeStrengthIndex:
		return modifiedRelativeStrengthIndex
	case AdaptiveRelativeStrengthIndex:
		return adaptiveRelativeStrengthIndex
	case AdaptiveSuperSmoother:
		return adaptiveSuperSmoother
	case AdaptiveStochastic:
		return adaptiveStochastic
	case AdaptiveBandPassIndicator:
		return adaptiveBandPassIndicator
	case AdaptiveCommodityChannelIndex:
		return adaptiveCommodityChannelIndex
	case SwamiCommodityChannelIndex:
		return swamiCommodityChannelIndex
	case SwamiRelativeStrengthIndex:
		return swamiRelativeStrengthIndex
	case SwamiStochastic:
		return swamiStochastic
	case SwamiAroon:
		return swamiAroon
	case SwamiConvolution:
		return swamiConvolution
	case SwamiMarketMode:
		return swamiMarketMode
	case SwamiSwingWave:
		return swamiSwingWave
	case ReverseEma:
		return reverseEma
	// ── joseph granville ───────────────────────────────────────────────────
	case OnBalanceVolume:
		return onBalanceVolume
	// ── larry williams ─────────────────────────────────────────────────────
	case UltimateOscillator:
		return ultimateOscillator
	case WilliamsPercentR:
		return williamsPercentR
	// ── manfred durschner ──────────────────────────────────────────────────
	case NewMovingAverage:
		return newMovingAverage
	// ── marc chaikin ───────────────────────────────────────────────────────
	case AdvanceDecline:
		return advanceDecline
	case AdvanceDeclineOscillator:
		return advanceDeclineOscillator
	// ── mark jurik ─────────────────────────────────────────────────────────
	case JurikAdaptiveRelativeTrendStrengthIndex:
		return jurikAdaptiveRelativeTrendStrengthIndex
	case JurikAdaptiveZeroLagVelocity:
		return jurikAdaptiveZeroLagVelocity
	case JurikCommodityChannelIndex:
		return jurikCommodityChannelIndex
	case JurikCompositeFractalBehaviorIndex:
		return jurikCompositeFractalBehaviorIndex
	case JurikDirectionalMovementIndex:
		return jurikDirectionalMovementIndex
	case JurikFractalAdaptiveZeroLagVelocity:
		return jurikFractalAdaptiveZeroLagVelocity
	case JurikMovingAverage:
		return jurikMovingAverage
	case JurikRelativeTrendStrengthIndex:
		return jurikRelativeTrendStrengthIndex
	case JurikTurningPointOscillator:
		return jurikTurningPointOscillator
	case JurikWaveletSampler:
		return jurikWaveletSampler
	case JurikZeroLagVelocity:
		return jurikZeroLagVelocity
	// ── patrick mulloy ─────────────────────────────────────────────────────
	case DoubleExponentialMovingAverage:
		return doubleExponentialMovingAverage
	case TripleExponentialMovingAverage:
		return tripleExponentialMovingAverage
	// ── perry kaufman ──────────────────────────────────────────────────────
	case KaufmanAdaptiveMovingAverage:
		return kaufmanAdaptiveMovingAverage
	// ── tim tillson ────────────────────────────────────────────────────────
	case T2ExponentialMovingAverage:
		return t2ExponentialMovingAverage
	case T3ExponentialMovingAverage:
		return t3ExponentialMovingAverage
	// ── tushar chande ──────────────────────────────────────────────────────
	case Aroon:
		return aroon
	case ChandeMomentumOscillator:
		return chandeMomentumOscillator
	case StochasticRelativeStrengthIndex:
		return stochasticRelativeStrengthIndex
	// ── vladimir kravchuk ──────────────────────────────────────────────────
	case AdaptiveTrendAndCycleFilter:
		return adaptiveTrendAndCycleFilter
	// ── welles wilder ──────────────────────────────────────────────────────
	case AverageDirectionalMovementIndex:
		return averageDirectionalMovementIndex
	case AverageDirectionalMovementIndexRating:
		return averageDirectionalMovementIndexRating
	case AverageTrueRange:
		return averageTrueRange
	case DirectionalIndicatorMinus:
		return directionalIndicatorMinus
	case DirectionalIndicatorPlus:
		return directionalIndicatorPlus
	case DirectionalMovementIndex:
		return directionalMovementIndex
	case DirectionalMovementMinus:
		return directionalMovementMinus
	case DirectionalMovementPlus:
		return directionalMovementPlus
	case NormalizedAverageTrueRange:
		return normalizedAverageTrueRange
	case ParabolicStopAndReverse:
		return parabolicStopAndReverse
	case RelativeStrengthIndex:
		return relativeStrengthIndex
	case TrueRange:
		return trueRange
	// ── custom ────────────────────────────────────────────────────────────
	case GoertzelSpectrum:
		return goertzelSpectrum
	case MaximumEntropySpectrum:
		return maximumEntropySpectrum
	// ── jean-philippe poton ───────────────────────────────────────────────
	case FractalDimensionIndex:
		return fractalDimensionIndex
	case FractalGraphDimensionIndex:
		return fractalGraphDimensionIndex
	case FractalAdaptiveSimpleMovingAverage:
		return fractalAdaptiveSimpleMovingAverage
	case FractalAdaptiveSimpleMovingAverage2:
		return fractalAdaptiveSimpleMovingAverage2
	case RescaledFractalAdaptiveSimpleMovingAverage:
		return rescaledFractalAdaptiveSimpleMovingAverage
	case FractalBands:
		return fractalBands
	case FractalBandsHybrideAdaptive:
		return fractalBandsHybrideAdaptive
	case FractionalBands:
		return fractionalBands
	case HurstDifference:
		return hurstDifference
	case SchaffTrendCycle:
		return schaffTrendCycle
	case AdaptiveExponentialMovingAverage:
		return adaptiveExponentialMovingAverage
	case InstantaneousSineWavePeriod:
		return instantaneousSineWavePeriod
	case PolynomialFitDerivative:
		return polynomialFitDerivative
	case MexicanHatWavelet:
		return mexicanHatWavelet
	case SincWaveletBandpass:
		return sincWaveletBandpass
	case ModifiedExponentialMovingAverage:
		return modifiedExponentialMovingAverage
	case VelocityCorrectedExponentialMovingAverage:
		return velocityCorrectedExponentialMovingAverage
	case PolynomialForecast:
		return polynomialForecast
	case ParabolicVertex:
		return parabolicVertex
	case CubicVertex:
		return cubicVertex
	case QuantumPriceLevels:
		return quantumPriceLevels
	case MovingMiniMax:
		return movingMiniMax
	case TrueStrengthIndex:
		return trueStrengthIndex
	case ErgodicOscillator:
		return ergodicOscillator
	case MeanDeviationIndex:
		return meanDeviationIndex
	case MacdIndex:
		return macdIndex
	case DoubleSmoothedMomenta:
		return doubleSmoothedMomenta
	case CandlestickMomentumIndex:
		return candlestickMomentumIndex
	case CandlestickStrengthIndex:
		return candlestickStrengthIndex
	case StochasticMomentumIndex:
		return stochasticMomentumIndex
	case DoubleSmoothedStochastic:
		return doubleSmoothedStochastic
	case DirectionalTrendIndex:
		return directionalTrendIndex
	case TickVolumeIndicator:
		return tickVolumeIndicator
	case SlopeDivergenceTsiFilter:
		return slopeDivergenceTsiFilter
	case AdxTypeFilter:
		return adxTypeFilter
	case NonambiguousTrendFilter:
		return nonambiguousTrendFilter
	case BartelsPeriodicityScore:
		return bartelsPeriodicityScore
	case CompleteCycleScanner:
		return completeCycleScanner
	case CompositeCycle:
		return compositeCycle
	case CyclePhaseScore:
		return cyclePhaseScore
	case CyclePolarity:
		return cyclePolarity
	case CycleStrength:
		return cycleStrength
	case CycleSwingMomentum:
		return cycleSwingMomentum
	case CyclicSmoothedRelativeStrengthIndex:
		return cyclicSmoothedRelativeStrengthIndex
	case DetrendedRhythmOscillators:
		return detrendedRhythmOscillators
	case DominantMarketVibration:
		return dominantMarketVibration
	case DynamicCycleExplorer:
		return dynamicCycleExplorer
	case GoertzelCycleSpectrum:
		return goertzelCycleSpectrum
	case HodrickPrescottSmoothingAndDetrending:
		return hodrickPrescottSmoothingAndDetrending
	case MetonicRelativeStrengthIndex:
		return metonicRelativeStrengthIndex
	case MetonicSentimentIndex:
		return metonicSentimentIndex
	case MetonicWilliamsPercentR:
		return metonicWilliamsPercentR
	case PhasingOscillator:
		return phasingOscillator
	case LarsVonThienenZeroLagExponentialMovingAverage:
		return larsVonThienenZeroLagExponentialMovingAverage
	default:
		return unknown
	}
}

// IsKnown determines if this indicator identifier is known.
func (i Identifier) IsKnown() bool {
	return i > AbsolutePriceOscillator && i < last
}

// MarshalJSON implements the Marshaler interface.
func (i Identifier) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown indicator identifier"
		extra  = 2   // Two bytes for quotes.
		dqc    = '"' // Double quote character.
	)

	s := i.String()
	if s == unknown {
		return nil, fmt.Errorf(errFmt, s)
	}

	b := make([]byte, 0, len(s)+extra)
	b = append(b, dqc)
	b = append(b, s...)
	b = append(b, dqc)

	return b, nil
}

// UnmarshalJSON implements the Unmarshaler interface.
//
//nolint:cyclop,funlen
func (i *Identifier) UnmarshalJSON(data []byte) error {
	const (
		errFmt = "cannot unmarshal '%s': unknown indicator identifier"
		dqs    = "\"" // Double quote string.
	)

	d := bytes.Trim(data, dqs)
	s := string(d)

	switch s {
	// ── common ────────────────────────────────────────────────────────────
	case absolutePriceOscillator:
		*i = AbsolutePriceOscillator
	case exponentialMovingAverage:
		*i = ExponentialMovingAverage
	case linearRegression:
		*i = LinearRegression
	case momentum:
		*i = Momentum
	case pearsonsCorrelationCoefficient:
		*i = PearsonsCorrelationCoefficient
	case rateOfChange:
		*i = RateOfChange
	case rateOfChangePercent:
		*i = RateOfChangePercent
	case rateOfChangeRatio:
		*i = RateOfChangeRatio
	case simpleMovingAverage:
		*i = SimpleMovingAverage
	case standardDeviation:
		*i = StandardDeviation
	case triangularMovingAverage:
		*i = TriangularMovingAverage
	case variance:
		*i = Variance
	case weightedMovingAverage:
		*i = WeightedMovingAverage
	// ── arnaud legoux ──────────────────────────────────────────────────────
	case arnaudLegouxMovingAverage:
		*i = ArnaudLegouxMovingAverage
	// ── donald lambert ─────────────────────────────────────────────────────
	case commodityChannelIndex:
		*i = CommodityChannelIndex
	// ── gene quong ─────────────────────────────────────────────────────────
	case moneyFlowIndex:
		*i = MoneyFlowIndex
	// ── george lane ────────────────────────────────────────────────────────
	case stochastic:
		*i = Stochastic
	// ── gerald appel ───────────────────────────────────────────────────────
	case movingAverageConvergenceDivergence:
		*i = MovingAverageConvergenceDivergence
	case percentagePriceOscillator:
		*i = PercentagePriceOscillator
	// ── igor livshin ───────────────────────────────────────────────────────
	case balanceOfPower:
		*i = BalanceOfPower
	// ── jack hutson ────────────────────────────────────────────────────────
	case tripleExponentialMovingAverageOscillator:
		*i = TripleExponentialMovingAverageOscillator
	// ── john bollinger ─────────────────────────────────────────────────────
	case bollingerBands:
		*i = BollingerBands
	case bollingerBandsTrend:
		*i = BollingerBandsTrend
	// ── john ehlers ────────────────────────────────────────────────────────
	case autoCorrelationIndicator:
		*i = AutoCorrelationIndicator
	case autoCorrelationPeriodogram:
		*i = AutoCorrelationPeriodogram
	case centerOfGravityOscillator:
		*i = CenterOfGravityOscillator
	case combBandPassSpectrum:
		*i = CombBandPassSpectrum
	case coronaSignalToNoiseRatio:
		*i = CoronaSignalToNoiseRatio
	case coronaSpectrum:
		*i = CoronaSpectrum
	case coronaSwingPosition:
		*i = CoronaSwingPosition
	case coronaTrendVigor:
		*i = CoronaTrendVigor
	case cyberCycle:
		*i = CyberCycle
	case discreteFourierTransformSpectrum:
		*i = DiscreteFourierTransformSpectrum
	case dominantCycle:
		*i = DominantCycle
	case fractalAdaptiveMovingAverage:
		*i = FractalAdaptiveMovingAverage
	case hilbertTransformerInstantaneousTrendLine:
		*i = HilbertTransformerInstantaneousTrendLine
	case instantaneousTrendLine:
		*i = InstantaneousTrendLine
	case mesaAdaptiveMovingAverage:
		*i = MesaAdaptiveMovingAverage
	case roofingFilter:
		*i = RoofingFilter
	case sineWave:
		*i = SineWave
	case superSmoother:
		*i = SuperSmoother
	case trendCycleMode:
		*i = TrendCycleMode
	case zeroLagErrorCorrectingExponentialMovingAverage:
		*i = ZeroLagErrorCorrectingExponentialMovingAverage
	case zeroLagExponentialMovingAverage:
		*i = ZeroLagExponentialMovingAverage
	case transformedDiscreteFourierTransformSpectrum:
		*i = TransformedDiscreteFourierTransformSpectrum
	case autoCorrelationHeatmap:
		*i = AutoCorrelationHeatmap
	case roofedAutoCorrelationHeatmap:
		*i = RoofedAutoCorrelationHeatmap
	case filterBankSpectrum:
		*i = FilterBankSpectrum
	case griffithsSpectrum:
		*i = GriffithsSpectrum
	case griffithsDominantCycle:
		*i = GriffithsDominantCycle
	case griffithsPredictor:
		*i = GriffithsPredictor
	case bandPassIndicator:
		*i = BandPassIndicator
	case decycler:
		*i = Decycler
	case decyclerOscillator:
		*i = DecyclerOscillator
	case hurstCoefficient:
		*i = HurstCoefficient
	case empiricalModeDecomposition:
		*i = EmpiricalModeDecomposition
	case deviationScaledMovingAverage:
		*i = DeviationScaledMovingAverage
	case deviationScaledOscillator:
		*i = DeviationScaledOscillator
	case ultimateSmoother:
		*i = UltimateSmoother
	case ultimateOscillatorEhlers:
		*i = UltimateOscillatorEhlers
	case ultimateBands:
		*i = UltimateBands
	case ultimateChannel:
		*i = UltimateChannel
	case ultimateStrengthIndex:
		*i = UltimateStrengthIndex
	case universalOscillator:
		*i = UniversalOscillator
	case syntheticOscillator:
		*i = SyntheticOscillator
	case elegantOscillator:
		*i = ElegantOscillator
	case cyberneticOscillator:
		*i = CyberneticOscillator
	case reflex:
		*i = Reflex
	case trendflex:
		*i = Trendflex
	case projectedMovingAverage:
		*i = ProjectedMovingAverage
	case laguerreFilter:
		*i = LaguerreFilter
	case laguerreOscillator:
		*i = LaguerreOscillator
	case movingAverageDifference:
		*i = MovingAverageDifference
	case movingAverageDifferenceHann:
		*i = MovingAverageDifferenceHann
	case autoCorrelationReversals:
		*i = AutoCorrelationReversals
	case correlationAngle:
		*i = CorrelationAngle
	case correlationTrend:
		*i = CorrelationTrend
	case vossPredictiveFilter:
		*i = VossPredictiveFilter
	case recursiveMedianFilter:
		*i = RecursiveMedianFilter
	case medianAverageAdaptiveFilter:
		*i = MedianAverageAdaptiveFilter
	case autoTuneFilter:
		*i = AutoTuneFilter
	case oneEuroFilter:
		*i = OneEuroFilter
	case superPassbandFilter:
		*i = SuperPassbandFilter
	case truncatedBandpassFilter:
		*i = TruncatedBandpassFilter
	case jackAndJill:
		*i = JackAndJill
	case quotientTransform:
		*i = QuotientTransform
	case fourierSeriesAnalysis:
		*i = FourierSeriesAnalysis
	case amDetector:
		*i = AmDetector
	case fmDemodulator:
		*i = FmDemodulator
	case reversionIndex:
		*i = ReversionIndex
	case relativeVigorIndex:
		*i = RelativeVigorIndex
	case continuationIndex:
		*i = ContinuationIndex
	case evenBetterSinewave:
		*i = EvenBetterSinewave
	case hilbertTransformerIndicator:
		*i = HilbertTransformerIndicator
	case mesaStochastic:
		*i = MesaStochastic
	case swissArmyKnife:
		*i = SwissArmyKnife
	case fisherAdaptiveRelativeStrengthIndex:
		*i = FisherAdaptiveRelativeStrengthIndex
	case fisherDeviationScaledOscillator:
		*i = FisherDeviationScaledOscillator
	case inverseFisherAdaptiveStochastic:
		*i = InverseFisherAdaptiveStochastic
	case inverseFisherCyberCycle:
		*i = InverseFisherCyberCycle
	case directionalMovementHann:
		*i = DirectionalMovementHann
	case rsiHann:
		*i = RsiHann
	case rsiNet:
		*i = RsiNet
	case rocketRsi:
		*i = RocketRsi
	case myRsi:
		*i = MyRsi
	case modifiedRelativeStrengthIndex:
		*i = ModifiedRelativeStrengthIndex
	case adaptiveRelativeStrengthIndex:
		*i = AdaptiveRelativeStrengthIndex
	case adaptiveSuperSmoother:
		*i = AdaptiveSuperSmoother
	case adaptiveStochastic:
		*i = AdaptiveStochastic
	case adaptiveBandPassIndicator:
		*i = AdaptiveBandPassIndicator
	case adaptiveCommodityChannelIndex:
		*i = AdaptiveCommodityChannelIndex
	case swamiCommodityChannelIndex:
		*i = SwamiCommodityChannelIndex
	case swamiRelativeStrengthIndex:
		*i = SwamiRelativeStrengthIndex
	case swamiStochastic:
		*i = SwamiStochastic
	case swamiAroon:
		*i = SwamiAroon
	case swamiConvolution:
		*i = SwamiConvolution
	case swamiMarketMode:
		*i = SwamiMarketMode
	case swamiSwingWave:
		*i = SwamiSwingWave
	case reverseEma:
		*i = ReverseEma
	// ── joseph granville ───────────────────────────────────────────────────
	case onBalanceVolume:
		*i = OnBalanceVolume
	// ── larry williams ─────────────────────────────────────────────────────
	case ultimateOscillator:
		*i = UltimateOscillator
	case williamsPercentR:
		*i = WilliamsPercentR
	// ── manfred durschner ──────────────────────────────────────────────────
	case newMovingAverage:
		*i = NewMovingAverage
	// ── marc chaikin ───────────────────────────────────────────────────────
	case advanceDecline:
		*i = AdvanceDecline
	case advanceDeclineOscillator:
		*i = AdvanceDeclineOscillator
	// ── mark jurik ─────────────────────────────────────────────────────────
	case jurikAdaptiveRelativeTrendStrengthIndex:
		*i = JurikAdaptiveRelativeTrendStrengthIndex
	case jurikAdaptiveZeroLagVelocity:
		*i = JurikAdaptiveZeroLagVelocity
	case jurikCommodityChannelIndex:
		*i = JurikCommodityChannelIndex
	case jurikCompositeFractalBehaviorIndex:
		*i = JurikCompositeFractalBehaviorIndex
	case jurikDirectionalMovementIndex:
		*i = JurikDirectionalMovementIndex
	case jurikFractalAdaptiveZeroLagVelocity:
		*i = JurikFractalAdaptiveZeroLagVelocity
	case jurikMovingAverage:
		*i = JurikMovingAverage
	case jurikRelativeTrendStrengthIndex:
		*i = JurikRelativeTrendStrengthIndex
	case jurikTurningPointOscillator:
		*i = JurikTurningPointOscillator
	case jurikWaveletSampler:
		*i = JurikWaveletSampler
	case jurikZeroLagVelocity:
		*i = JurikZeroLagVelocity
	// ── patrick mulloy ─────────────────────────────────────────────────────
	case doubleExponentialMovingAverage:
		*i = DoubleExponentialMovingAverage
	case tripleExponentialMovingAverage:
		*i = TripleExponentialMovingAverage
	// ── perry kaufman ──────────────────────────────────────────────────────
	case kaufmanAdaptiveMovingAverage:
		*i = KaufmanAdaptiveMovingAverage
	// ── tim tillson ────────────────────────────────────────────────────────
	case t2ExponentialMovingAverage:
		*i = T2ExponentialMovingAverage
	case t3ExponentialMovingAverage:
		*i = T3ExponentialMovingAverage
	// ── tushar chande ──────────────────────────────────────────────────────
	case aroon:
		*i = Aroon
	case chandeMomentumOscillator:
		*i = ChandeMomentumOscillator
	case stochasticRelativeStrengthIndex:
		*i = StochasticRelativeStrengthIndex
	// ── vladimir kravchuk ──────────────────────────────────────────────────
	case adaptiveTrendAndCycleFilter:
		*i = AdaptiveTrendAndCycleFilter
	// ── welles wilder ──────────────────────────────────────────────────────
	case averageDirectionalMovementIndex:
		*i = AverageDirectionalMovementIndex
	case averageDirectionalMovementIndexRating:
		*i = AverageDirectionalMovementIndexRating
	case averageTrueRange:
		*i = AverageTrueRange
	case directionalIndicatorMinus:
		*i = DirectionalIndicatorMinus
	case directionalIndicatorPlus:
		*i = DirectionalIndicatorPlus
	case directionalMovementIndex:
		*i = DirectionalMovementIndex
	case directionalMovementMinus:
		*i = DirectionalMovementMinus
	case directionalMovementPlus:
		*i = DirectionalMovementPlus
	case normalizedAverageTrueRange:
		*i = NormalizedAverageTrueRange
	case parabolicStopAndReverse:
		*i = ParabolicStopAndReverse
	case relativeStrengthIndex:
		*i = RelativeStrengthIndex
	case trueRange:
		*i = TrueRange
	// ── custom ────────────────────────────────────────────────────────────
	case goertzelSpectrum:
		*i = GoertzelSpectrum
	case maximumEntropySpectrum:
		*i = MaximumEntropySpectrum
	// ── jean-philippe poton ───────────────────────────────────────────────
	case fractalDimensionIndex:
		*i = FractalDimensionIndex
	case fractalGraphDimensionIndex:
		*i = FractalGraphDimensionIndex
	case fractalAdaptiveSimpleMovingAverage:
		*i = FractalAdaptiveSimpleMovingAverage
	case fractalAdaptiveSimpleMovingAverage2:
		*i = FractalAdaptiveSimpleMovingAverage2
	case rescaledFractalAdaptiveSimpleMovingAverage:
		*i = RescaledFractalAdaptiveSimpleMovingAverage
	case fractalBands:
		*i = FractalBands
	case fractalBandsHybrideAdaptive:
		*i = FractalBandsHybrideAdaptive
	case fractionalBands:
		*i = FractionalBands
	case hurstDifference:
		*i = HurstDifference
	case schaffTrendCycle:
		*i = SchaffTrendCycle
	case adaptiveExponentialMovingAverage:
		*i = AdaptiveExponentialMovingAverage
	case instantaneousSineWavePeriod:
		*i = InstantaneousSineWavePeriod
	case polynomialFitDerivative:
		*i = PolynomialFitDerivative
	case mexicanHatWavelet:
		*i = MexicanHatWavelet
	case sincWaveletBandpass:
		*i = SincWaveletBandpass
	case modifiedExponentialMovingAverage:
		*i = ModifiedExponentialMovingAverage
	case velocityCorrectedExponentialMovingAverage:
		*i = VelocityCorrectedExponentialMovingAverage
	case polynomialForecast:
		*i = PolynomialForecast
	case parabolicVertex:
		*i = ParabolicVertex
	case cubicVertex:
		*i = CubicVertex
	case quantumPriceLevels:
		*i = QuantumPriceLevels
	case movingMiniMax:
		*i = MovingMiniMax
	case trueStrengthIndex:
		*i = TrueStrengthIndex
	case ergodicOscillator:
		*i = ErgodicOscillator
	case meanDeviationIndex:
		*i = MeanDeviationIndex
	case macdIndex:
		*i = MacdIndex
	case doubleSmoothedMomenta:
		*i = DoubleSmoothedMomenta
	case candlestickMomentumIndex:
		*i = CandlestickMomentumIndex
	case candlestickStrengthIndex:
		*i = CandlestickStrengthIndex
	case stochasticMomentumIndex:
		*i = StochasticMomentumIndex
	case doubleSmoothedStochastic:
		*i = DoubleSmoothedStochastic
	case directionalTrendIndex:
		*i = DirectionalTrendIndex
	case tickVolumeIndicator:
		*i = TickVolumeIndicator
	case slopeDivergenceTsiFilter:
		*i = SlopeDivergenceTsiFilter
	case adxTypeFilter:
		*i = AdxTypeFilter
	case nonambiguousTrendFilter:
		*i = NonambiguousTrendFilter
	case bartelsPeriodicityScore:
		*i = BartelsPeriodicityScore
	case completeCycleScanner:
		*i = CompleteCycleScanner
	case compositeCycle:
		*i = CompositeCycle
	case cyclePhaseScore:
		*i = CyclePhaseScore
	case cyclePolarity:
		*i = CyclePolarity
	case cycleStrength:
		*i = CycleStrength
	case cycleSwingMomentum:
		*i = CycleSwingMomentum
	case cyclicSmoothedRelativeStrengthIndex:
		*i = CyclicSmoothedRelativeStrengthIndex
	case detrendedRhythmOscillators:
		*i = DetrendedRhythmOscillators
	case dominantMarketVibration:
		*i = DominantMarketVibration
	case dynamicCycleExplorer:
		*i = DynamicCycleExplorer
	case goertzelCycleSpectrum:
		*i = GoertzelCycleSpectrum
	case hodrickPrescottSmoothingAndDetrending:
		*i = HodrickPrescottSmoothingAndDetrending
	case metonicRelativeStrengthIndex:
		*i = MetonicRelativeStrengthIndex
	case metonicSentimentIndex:
		*i = MetonicSentimentIndex
	case metonicWilliamsPercentR:
		*i = MetonicWilliamsPercentR
	case phasingOscillator:
		*i = PhasingOscillator
	case larsVonThienenZeroLagExponentialMovingAverage:
		*i = LarsVonThienenZeroLagExponentialMovingAverage
	default:
		return fmt.Errorf(errFmt, s)
	}

	return nil
}
