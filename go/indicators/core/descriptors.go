package core

import (
	"zpano/indicators/core/outputs/shape"
)

// descriptors is the static registry of taxonomic descriptors for all implemented indicators.
//
// Output Kind values mirror each indicator package's Output enumeration, which starts
// at iota+1; they are written here as integer literals with a comment naming the constant.
//
//nolint:funlen,maintidx
var descriptors = map[Identifier]Descriptor{

	// ── common ────────────────────────────────────────────────────────────

	AbsolutePriceOscillator: {
		Identifier: AbsolutePriceOscillator, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	ExponentialMovingAverage: {
		Identifier: ExponentialMovingAverage, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	LinearRegression: {
		Identifier: LinearRegression, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Forecast */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 3 /* Intercept */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 4 /* SlopeRad */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 5 /* SlopeDeg */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	Momentum: {
		Identifier: Momentum, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	PearsonsCorrelationCoefficient: {
		Identifier: PearsonsCorrelationCoefficient, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Correlation, Pane: Own}},
	},
	RateOfChange: {
		Identifier: RateOfChange, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	RateOfChangePercent: {
		Identifier: RateOfChangePercent, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	RateOfChangeRatio: {
		Identifier: RateOfChangeRatio, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	SimpleMovingAverage: {
		Identifier: SimpleMovingAverage, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	StandardDeviation: {
		Identifier: StandardDeviation, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Volatility, Pane: Own}},
	},
	TriangularMovingAverage: {
		Identifier: TriangularMovingAverage, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	Variance: {
		Identifier: Variance, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Volatility, Pane: Own}},
	},
	WeightedMovingAverage: {
		Identifier: WeightedMovingAverage, Family: "Common",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},

	// ── arnaud legoux ──────────────────────────────────────────────────────

	ArnaudLegouxMovingAverage: {
		Identifier: ArnaudLegouxMovingAverage, Family: "Arnaud Legoux",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},

	// ── donald lambert ─────────────────────────────────────────────────────

	CommodityChannelIndex: {
		Identifier: CommodityChannelIndex, Family: "Donald Lambert",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},

	// ── gene quong ─────────────────────────────────────────────────────────

	MoneyFlowIndex: {
		Identifier: MoneyFlowIndex, Family: "Gene Quong",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: AggregateBarVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},

	// ── george lane ────────────────────────────────────────────────────────

	Stochastic: {
		Identifier: Stochastic, Family: "George Lane",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* FastK */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* SlowK */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 3 /* SlowD */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	// ── gerald appel ───────────────────────────────────────────────────────

	MovingAverageConvergenceDivergence: {
		Identifier: MovingAverageConvergenceDivergence, Family: "Gerald Appel",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* MACD */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 3 /* Histogram */, Shape: shape.Scalar, Role: Histogram, Pane: Own},
		},
	},
	PercentagePriceOscillator: {
		Identifier: PercentagePriceOscillator, Family: "Gerald Appel",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	// ── igor livshin ───────────────────────────────────────────────────────

	BalanceOfPower: {
		Identifier: BalanceOfPower, Family: "Igor Livshin",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},

	// ── jack hutson ────────────────────────────────────────────────────────

	TripleExponentialMovingAverageOscillator: {
		Identifier: TripleExponentialMovingAverageOscillator, Family: "Jack Hutson",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	// ── john bollinger ─────────────────────────────────────────────────────

	BollingerBands: {
		Identifier: BollingerBands, Family: "John Bollinger",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 2 /* Middle */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 3 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 4 /* BandWidth */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 5 /* PercentBand */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 6 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	BollingerBandsTrend: {
		Identifier: BollingerBandsTrend, Family: "John Bollinger",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	// ── john ehlers ────────────────────────────────────────────────────────

	AutoCorrelationIndicator: {
		Identifier: AutoCorrelationIndicator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Correlation, Pane: Own}},
	},
	AutoCorrelationPeriodogram: {
		Identifier: AutoCorrelationPeriodogram, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	CenterOfGravityOscillator: {
		Identifier: CenterOfGravityOscillator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Trigger */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},
	CombBandPassSpectrum: {
		Identifier: CombBandPassSpectrum, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	CoronaSignalToNoiseRatio: {
		Identifier: CoronaSignalToNoiseRatio, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* SignalToNoiseRatio */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},
	CoronaSpectrum: {
		Identifier: CoronaSpectrum, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* DominantCycleMedian */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	CoronaSwingPosition: {
		Identifier: CoronaSwingPosition, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* SwingPosition */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},
	CoronaTrendVigor: {
		Identifier: CoronaTrendVigor, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* TrendVigor */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	CyberCycle: {
		Identifier: CyberCycle, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},
	DiscreteFourierTransformSpectrum: {
		Identifier: DiscreteFourierTransformSpectrum, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	DominantCycle: {
		Identifier: DominantCycle, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* RawPeriod */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 2 /* Period */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* Phase */, Shape: shape.Scalar, Role: CyclePhase, Pane: Own},
		},
	},
	FractalAdaptiveMovingAverage: {
		Identifier: FractalAdaptiveMovingAverage, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Fdim */, Shape: shape.Scalar, Role: FractalDimension, Pane: Own},
		},
	},
	HilbertTransformerInstantaneousTrendLine: {
		Identifier: HilbertTransformerInstantaneousTrendLine, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* DominantCyclePeriod */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	InstantaneousTrendLine: {
		Identifier: InstantaneousTrendLine, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Trigger */, Shape: shape.Scalar, Role: Signal, Pane: Price},
		},
	},
	MesaAdaptiveMovingAverage: {
		Identifier: MesaAdaptiveMovingAverage, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value (MAMA) */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Fama */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 3 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	RoofingFilter: {
		Identifier: RoofingFilter, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	SineWave: {
		Identifier: SineWave, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Lead */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 3 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Own},
			{Kind: 4 /* DominantCyclePeriod */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 5 /* DominantCyclePhase */, Shape: shape.Scalar, Role: CyclePhase, Pane: Own},
		},
	},
	SuperSmoother: {
		Identifier: SuperSmoother, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	TrendCycleMode: {
		Identifier: TrendCycleMode, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own},
			{Kind: 2 /* IsTrendMode */, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own},
			{Kind: 3 /* IsCycleMode */, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own},
			{Kind: 4 /* InstantaneousTrendLine */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 5 /* SineWave */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 6 /* SineWaveLead */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 7 /* DominantCyclePeriod */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 8 /* DominantCyclePhase */, Shape: shape.Scalar, Role: CyclePhase, Pane: Own},
		},
	},
	ZeroLagErrorCorrectingExponentialMovingAverage: {
		Identifier: ZeroLagErrorCorrectingExponentialMovingAverage, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Ema */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	ZeroLagExponentialMovingAverage: {
		Identifier: ZeroLagExponentialMovingAverage, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	TransformedDiscreteFourierTransformSpectrum: {
		Identifier: TransformedDiscreteFourierTransformSpectrum, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	AutoCorrelationHeatmap: {
		Identifier: AutoCorrelationHeatmap, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Correlation, Pane: Own},
		},
	},
	RoofedAutoCorrelationHeatmap: {
		Identifier: RoofedAutoCorrelationHeatmap, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Correlation, Pane: Own},
		},
	},
	FilterBankSpectrum: {
		Identifier: FilterBankSpectrum, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* Sine */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 4 /* Cosine */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},
	GriffithsSpectrum: {
		Identifier: GriffithsSpectrum, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
			{Kind: 2 /* InstantaneousPeriod */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	GriffithsDominantCycle: {
		Identifier: GriffithsDominantCycle, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	GriffithsPredictor: {
		Identifier: GriffithsPredictor, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Signal */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Prediction */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},
	BandPassIndicator: {
		Identifier: BandPassIndicator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Signal */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Trigger */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},
	Decycler: {
		Identifier: Decycler, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	DecyclerOscillator: {
		Identifier: DecyclerOscillator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	HurstCoefficient: {
		Identifier: HurstCoefficient, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: FractalDimension, Pane: Own},
		},
	},
	EmpiricalModeDecomposition: {
		Identifier: EmpiricalModeDecomposition, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Trend */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* AveragePeak */, Shape: shape.Scalar, Role: Envelope, Pane: Own},
			{Kind: 3 /* FractionAveragePeak */, Shape: shape.Scalar, Role: Envelope, Pane: Own},
			{Kind: 4 /* AverageValley */, Shape: shape.Scalar, Role: Envelope, Pane: Own},
			{Kind: 5 /* FractionAverageValley */, Shape: shape.Scalar, Role: Envelope, Pane: Own},
		},
	},
	DeviationScaledMovingAverage: {
		Identifier: DeviationScaledMovingAverage, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	DeviationScaledOscillator: {
		Identifier: DeviationScaledOscillator, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	UltimateSmoother: {
		Identifier: UltimateSmoother, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	UltimateOscillatorEhlers: {
		Identifier: UltimateOscillatorEhlers, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	UltimateBands: {
		Identifier: UltimateBands, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Center */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* StandardDeviation */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 3 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 4 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 5 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	UltimateChannel: {
		Identifier: UltimateChannel, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Center */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* SmoothedTrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 3 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 4 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 5 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	UltimateStrengthIndex: {
		Identifier: UltimateStrengthIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},
	UniversalOscillator: {
		Identifier: UniversalOscillator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},
	SyntheticOscillator: {
		Identifier: SyntheticOscillator, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},
	ElegantOscillator: {
		Identifier: ElegantOscillator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	CyberneticOscillator: {
		Identifier: CyberneticOscillator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	Reflex: {
		Identifier: Reflex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	Trendflex: {
		Identifier: Trendflex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	ProjectedMovingAverage: {
		Identifier: ProjectedMovingAverage, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Slope */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 3 /* Prediction */, Shape: shape.Scalar, Role: Forecast, Pane: Price},
			{Kind: 4 /* SlopePrediction */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 5 /* Sma */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	LaguerreFilter: {
		Identifier: LaguerreFilter, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* UltimateSmoother */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	LaguerreOscillator: {
		Identifier: LaguerreOscillator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	MovingAverageDifference: {
		Identifier: MovingAverageDifference, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	MovingAverageDifferenceHann: {
		Identifier: MovingAverageDifferenceHann, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	AutoCorrelationReversals: {
		Identifier: AutoCorrelationReversals, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Reversal */, Shape: shape.Scalar, Role: Reversal, Pane: Own},
			{Kind: 2 /* SignChanges */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},
	CorrelationAngle: {
		Identifier: CorrelationAngle, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Angle */, Shape: shape.Scalar, Role: CyclePhase, Pane: Own},
			{Kind: 2 /* State */, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own},
			{Kind: 3 /* Real */, Shape: shape.Scalar, Role: Correlation, Pane: Own},
			{Kind: 4 /* Imag */, Shape: shape.Scalar, Role: Correlation, Pane: Own},
		},
	},
	CorrelationTrend: {
		Identifier: CorrelationTrend, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Correlation, Pane: Own},
		},
	},
	VossPredictiveFilter: {
		Identifier: VossPredictiveFilter, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Voss */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Bandpass */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},
	RecursiveMedianFilter: {
		Identifier: RecursiveMedianFilter, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	MedianAverageAdaptiveFilter: {
		Identifier: MedianAverageAdaptiveFilter, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	AutoTuneFilter: {
		Identifier: AutoTuneFilter, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Bandpass */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Roc */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 3 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 4 /* MinCorr */, Shape: shape.Scalar, Role: Correlation, Pane: Own},
			{Kind: 5 /* Filt */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	OneEuroFilter: {
		Identifier: OneEuroFilter, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},
	SuperPassbandFilter: {
		Identifier: SuperPassbandFilter, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Passband */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Rms */, Shape: shape.Scalar, Role: Envelope, Pane: Own},
			{Kind: 3 /* NegativeRms */, Shape: shape.Scalar, Role: Envelope, Pane: Own},
			{Kind: 4 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Own},
		},
	},
	TruncatedBandpassFilter: {
		Identifier: TruncatedBandpassFilter, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* TruncatedBandpass */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Bandpass */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	JackAndJill: {
		Identifier: JackAndJill, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Jack */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Jill */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 3 /* Osc */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 4 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	QuotientTransform: {
		Identifier: QuotientTransform, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	FourierSeriesAnalysis: {
		Identifier: FourierSeriesAnalysis, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Wave */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* ROC */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	AmDetector: {
		Identifier: AmDetector, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Volatility, Pane: Own}},
	},

	FmDemodulator: {
		Identifier: FmDemodulator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	ReversionIndex: {
		Identifier: ReversionIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Ratio */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Smooth */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 3 /* Trigger */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 4 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Own},
		},
	},

	RelativeVigorIndex: {
		Identifier: RelativeVigorIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	ContinuationIndex: {
		Identifier: ContinuationIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},

	EvenBetterSinewave: {
		Identifier: EvenBetterSinewave, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},

	HilbertTransformerIndicator: {
		Identifier: HilbertTransformerIndicator, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Real */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Imaginary */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	MesaStochastic: {
		Identifier: MesaStochastic, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	SwissArmyKnife: {
		Identifier: SwissArmyKnife, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	FisherAdaptiveRelativeStrengthIndex: {
		Identifier: FisherAdaptiveRelativeStrengthIndex, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* LookbackLength */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},

	FisherDeviationScaledOscillator: {
		Identifier: FisherDeviationScaledOscillator, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	InverseFisherAdaptiveStochastic: {
		Identifier: InverseFisherAdaptiveStochastic, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Trigger */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 3 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 4 /* LookbackLength */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},
	InverseFisherCyberCycle: {
		Identifier: InverseFisherCyberCycle, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},
	DirectionalMovementHann: {
		Identifier: DirectionalMovementHann, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Directional, Pane: Own}},
	},
	RsiHann: {
		Identifier: RsiHann, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},
	RsiNet: {
		Identifier: RsiNet, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* MyRSI */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* NET */, Shape: shape.Scalar, Role: Correlation, Pane: Own},
		},
	},

	RocketRsi: {
		Identifier: RocketRsi, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	MyRsi: {
		Identifier: MyRsi, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	ModifiedRelativeStrengthIndex: {
		Identifier: ModifiedRelativeStrengthIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	AdaptiveRelativeStrengthIndex: {
		Identifier: AdaptiveRelativeStrengthIndex, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* LookbackLength */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},

	AdaptiveSuperSmoother: {
		Identifier: AdaptiveSuperSmoother, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* SS */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* FixedSS */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 3 /* Osc */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 4 /* Period */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},

	AdaptiveStochastic: {
		Identifier: AdaptiveStochastic, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* LookbackLength */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},

	AdaptiveBandPassIndicator: {
		Identifier: AdaptiveBandPassIndicator, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Signal */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Trigger */, Shape: shape.Scalar, Role: Signal, Pane: Own},
			{Kind: 3 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 4 /* TunedPeriod */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},

	AdaptiveCommodityChannelIndex: {
		Identifier: AdaptiveCommodityChannelIndex, Family: "John Ehlers",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* LookbackLength */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
		},
	},

	SwamiCommodityChannelIndex: {
		Identifier: SwamiCommodityChannelIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: BoundedOscillator, Pane: Own},
		},
	},

	SwamiRelativeStrengthIndex: {
		Identifier: SwamiRelativeStrengthIndex, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: BoundedOscillator, Pane: Own},
		},
	},

	SwamiStochastic: {
		Identifier: SwamiStochastic, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: BoundedOscillator, Pane: Own},
		},
	},

	SwamiAroon: {
		Identifier: SwamiAroon, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: RegimeFlag, Pane: Own},
		},
	},

	SwamiConvolution: {
		Identifier: SwamiConvolution, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: BoundedOscillator, Pane: Own},
		},
	},

	SwamiMarketMode: {
		Identifier: SwamiMarketMode, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: RegimeFlag, Pane: Own},
		},
	},

	SwamiSwingWave: {
		Identifier: SwamiSwingWave, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Oscillator, Pane: Own},
		},
	},

	ReverseEma: {
		Identifier: ReverseEma, Family: "John Ehlers",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	// ── joseph granville ───────────────────────────────────────────────────

	OnBalanceVolume: {
		Identifier: OnBalanceVolume, Family: "Joseph Granville",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: AggregateBarVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: VolumeFlow, Pane: Own}},
	},

	// ── larry williams ─────────────────────────────────────────────────────

	UltimateOscillator: {
		Identifier: UltimateOscillator, Family: "Larry Williams",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},
	WilliamsPercentR: {
		Identifier: WilliamsPercentR, Family: "Larry Williams",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},

	// ── manfred durschner ──────────────────────────────────────────────────

	// ── lars von thienen ──────────────────────────────────────────────────
	BartelsPeriodicityScore:                       {Identifier: BartelsPeriodicityScore, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: Oscillator, Pane: Own}}},
	CompleteCycleScanner:                          {Identifier: CompleteCycleScanner, Family: "Lars von Thienen", Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}, {Kind: 2, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: Oscillator, Pane: Own}}},
	CompositeCycle:                                {Identifier: CompositeCycle, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}}},
	CyclePhaseScore:                               {Identifier: CyclePhaseScore, Family: "Lars von Thienen", Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}}},
	CyclePolarity:                                 {Identifier: CyclePolarity, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 5, Shape: shape.Scalar, Role: Oscillator, Pane: Own}}},
	CycleStrength:                                 {Identifier: CycleStrength, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}}},
	CycleSwingMomentum:                            {Identifier: CycleSwingMomentum, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: Envelope, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: Envelope, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own}, {Kind: 5, Shape: shape.Band, Role: Envelope, Pane: Own}}},
	CyclicSmoothedRelativeStrengthIndex:           {Identifier: CyclicSmoothedRelativeStrengthIndex, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: Envelope, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: Envelope, Pane: Own}, {Kind: 4, Shape: shape.Band, Role: Envelope, Pane: Own}}},
	DetrendedRhythmOscillators:                    {Identifier: DetrendedRhythmOscillators, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: RegimeFlag, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 5, Shape: shape.Scalar, Role: Reversal, Pane: Own}}},
	DominantMarketVibration:                       {Identifier: DominantMarketVibration, Family: "Lars von Thienen", Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 5, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 6, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 7, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 8, Shape: shape.Scalar, Role: Reversal, Pane: Own}, {Kind: 9, Shape: shape.Scalar, Role: Reversal, Pane: Own}}},
	DynamicCycleExplorer:                          {Identifier: DynamicCycleExplorer, Family: "Lars von Thienen", Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: Reversal, Pane: Own}, {Kind: 5, Shape: shape.Scalar, Role: Reversal, Pane: Own}, {Kind: 6, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 7, Shape: shape.Scalar, Role: Reversal, Pane: Own}, {Kind: 8, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}, {Kind: 9, Shape: shape.Polyline, Role: Polyline, Pane: Own}}},
	GoertzelCycleSpectrum:                         {Identifier: GoertzelCycleSpectrum, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}, {Kind: 2, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}, {Kind: 3, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 5, Shape: shape.Scalar, Role: Oscillator, Pane: Own}, {Kind: 6, Shape: shape.Scalar, Role: CyclePhase, Pane: Own}}},
	HodrickPrescottSmoothingAndDetrending:         {Identifier: HodrickPrescottSmoothingAndDetrending, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: Smoother, Pane: Price}, {Kind: 2, Shape: shape.Scalar, Role: Oscillator, Pane: Own}}},
	MetonicRelativeStrengthIndex:                  {Identifier: MetonicRelativeStrengthIndex, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}}},
	MetonicSentimentIndex:                         {Identifier: MetonicSentimentIndex, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: Smoother, Pane: Price}, {Kind: 4, Shape: shape.Scalar, Role: Smoother, Pane: Price}}},
	MetonicWilliamsPercentR:                       {Identifier: MetonicWilliamsPercentR, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}}},
	PhasingOscillator:                             {Identifier: PhasingOscillator, Family: "Lars von Thienen", Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 2, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 3, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}, {Kind: 4, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}, {Kind: 5, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own}}},
	LarsVonThienenZeroLagExponentialMovingAverage: {Identifier: LarsVonThienenZeroLagExponentialMovingAverage, Family: "Lars von Thienen", Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume, Outputs: []OutputDescriptor{{Kind: 1, Shape: shape.Scalar, Role: Smoother, Pane: Price}}},

	NewMovingAverage: {
		Identifier: NewMovingAverage, Family: "Manfred Dürschner",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},

	// ── marc chaikin ───────────────────────────────────────────────────────

	AdvanceDecline: {
		Identifier: AdvanceDecline, Family: "Marc Chaikin",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: AggregateBarVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: VolumeFlow, Pane: Own}},
	},
	AdvanceDeclineOscillator: {
		Identifier: AdvanceDeclineOscillator, Family: "Marc Chaikin",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: AggregateBarVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: VolumeFlow, Pane: Own}},
	},

	// ── mark jurik ─────────────────────────────────────────────────────────

	JurikAdaptiveRelativeTrendStrengthIndex: {
		Identifier: JurikAdaptiveRelativeTrendStrengthIndex, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikAdaptiveZeroLagVelocity: {
		Identifier: JurikAdaptiveZeroLagVelocity, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikCommodityChannelIndex: {
		Identifier: JurikCommodityChannelIndex, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikCompositeFractalBehaviorIndex: {
		Identifier: JurikCompositeFractalBehaviorIndex, Family: "Mark Jurik",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikDirectionalMovementIndex: {
		Identifier: JurikDirectionalMovementIndex, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Bipolar */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Plus */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 3 /* Minus */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	JurikFractalAdaptiveZeroLagVelocity: {
		Identifier: JurikFractalAdaptiveZeroLagVelocity, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikMovingAverage: {
		Identifier: JurikMovingAverage, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* MovingAverage */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	JurikRelativeTrendStrengthIndex: {
		Identifier: JurikRelativeTrendStrengthIndex, Family: "Mark Jurik",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikTurningPointOscillator: {
		Identifier: JurikTurningPointOscillator, Family: "Mark Jurik",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	JurikWaveletSampler: {
		Identifier: JurikWaveletSampler, Family: "Mark Jurik",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	JurikZeroLagVelocity: {
		Identifier: JurikZeroLagVelocity, Family: "Mark Jurik",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},

	// ── patrick mulloy ─────────────────────────────────────────────────────

	DoubleExponentialMovingAverage: {
		Identifier: DoubleExponentialMovingAverage, Family: "Patrick Mulloy",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	TripleExponentialMovingAverage: {
		Identifier: TripleExponentialMovingAverage, Family: "Patrick Mulloy",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},

	// ── perry kaufman ──────────────────────────────────────────────────────

	KaufmanAdaptiveMovingAverage: {
		Identifier: KaufmanAdaptiveMovingAverage, Family: "Perry Kaufman",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},

	// ── tim tillson ────────────────────────────────────────────────────────

	T2ExponentialMovingAverage: {
		Identifier: T2ExponentialMovingAverage, Family: "Tim Tillson",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	T3ExponentialMovingAverage: {
		Identifier: T3ExponentialMovingAverage, Family: "Tim Tillson",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},

	// ── tushar chande ──────────────────────────────────────────────────────

	Aroon: {
		Identifier: Aroon, Family: "Tushar Chande",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Up */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Down */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 3 /* Osc */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	ChandeMomentumOscillator: {
		Identifier: ChandeMomentumOscillator, Family: "Tushar Chande",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},
	StochasticRelativeStrengthIndex: {
		Identifier: StochasticRelativeStrengthIndex, Family: "Tushar Chande",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* FastK */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* FastD */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	// ── vladimir kravchuk ──────────────────────────────────────────────────

	AdaptiveTrendAndCycleFilter: {
		Identifier: AdaptiveTrendAndCycleFilter, Family: "Vladimir Kravchuk",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Fatl */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Satl */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 3 /* Rftl */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 4 /* Rstl */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 5 /* Rbci */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 6 /* Ftlm */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 7 /* Stlm */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 8 /* Pcci */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	// ── welles wilder ──────────────────────────────────────────────────────

	AverageDirectionalMovementIndex: {
		Identifier: AverageDirectionalMovementIndex, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* DirectionalMovementIndex */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 3 /* DirectionalIndicatorPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 4 /* DirectionalIndicatorMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 5 /* DirectionalMovementPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 6 /* DirectionalMovementMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 7 /* AverageTrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 8 /* TrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
		},
	},
	AverageDirectionalMovementIndexRating: {
		Identifier: AverageDirectionalMovementIndexRating, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* AverageDirectionalMovementIndex */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 3 /* DirectionalMovementIndex */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 4 /* DirectionalIndicatorPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 5 /* DirectionalIndicatorMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 6 /* DirectionalMovementPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 7 /* DirectionalMovementMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 8 /* AverageTrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 9 /* TrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
		},
	},
	AverageTrueRange: {
		Identifier: AverageTrueRange, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Volatility, Pane: Own}},
	},
	DirectionalIndicatorMinus: {
		Identifier: DirectionalIndicatorMinus, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 2 /* DirectionalMovementMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 3 /* AverageTrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 4 /* TrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
		},
	},
	DirectionalIndicatorPlus: {
		Identifier: DirectionalIndicatorPlus, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 2 /* DirectionalMovementPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 3 /* AverageTrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 4 /* TrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
		},
	},
	DirectionalMovementIndex: {
		Identifier: DirectionalMovementIndex, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* DirectionalIndicatorPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 3 /* DirectionalIndicatorMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 4 /* DirectionalMovementPlus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 5 /* DirectionalMovementMinus */, Shape: shape.Scalar, Role: Directional, Pane: Own},
			{Kind: 6 /* AverageTrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 7 /* TrueRange */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
		},
	},
	DirectionalMovementMinus: {
		Identifier: DirectionalMovementMinus, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Directional, Pane: Own}},
	},
	DirectionalMovementPlus: {
		Identifier: DirectionalMovementPlus, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Directional, Pane: Own}},
	},
	NormalizedAverageTrueRange: {
		Identifier: NormalizedAverageTrueRange, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Volatility, Pane: Own}},
	},
	ParabolicStopAndReverse: {
		Identifier: ParabolicStopAndReverse, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Overlay, Pane: Price}},
	},
	RelativeStrengthIndex: {
		Identifier: RelativeStrengthIndex, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own}},
	},
	TrueRange: {
		Identifier: TrueRange, Family: "Welles Wilder",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Volatility, Pane: Own}},
	},

	// ── custom ────────────────────────────────────────────────────────────

	GoertzelSpectrum: {
		Identifier: GoertzelSpectrum, Family: "Custom",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}},
	},
	MaximumEntropySpectrum: {
		Identifier: MaximumEntropySpectrum, Family: "Custom",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own}},
	},

	// ── jean-philippe poton ───────────────────────────────────────────────

	FractalDimensionIndex: {
		Identifier: FractalDimensionIndex, Family: "Jean-Philippe Poton",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own}},
	},
	FractalGraphDimensionIndex: {
		Identifier: FractalGraphDimensionIndex, Family: "Jean-Philippe Poton",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Fgdi */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Upper */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 3 /* Lower */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 4 /* Stddev */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 5 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Own},
		},
	},
	FractalAdaptiveSimpleMovingAverage: {
		Identifier: FractalAdaptiveSimpleMovingAverage, Family: "Jean-Philippe Poton",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	FractalAdaptiveSimpleMovingAverage2: {
		Identifier: FractalAdaptiveSimpleMovingAverage2, Family: "Jean-Philippe Poton",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	RescaledFractalAdaptiveSimpleMovingAverage: {
		Identifier: RescaledFractalAdaptiveSimpleMovingAverage, Family: "Jean-Philippe Poton",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price}},
	},
	FractalBands: {
		Identifier: FractalBands, Family: "Jean-Philippe Poton",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Frasma2 */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 3 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 4 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	FractalBandsHybrideAdaptive: {
		Identifier: FractalBandsHybrideAdaptive, Family: "Jean-Philippe Poton",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Frasma2 */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 3 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 4 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	FractionalBands: {
		Identifier: FractionalBands, Family: "Jean-Philippe Poton",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Frasma2 */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 3 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
			{Kind: 4 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
		},
	},
	HurstDifference: {
		Identifier: HurstDifference, Family: "Jean-Philippe Poton",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* HurstDiff */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Fgdi */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	// ── doug schaff ───────────────────────────────────────────────────────

	SchaffTrendCycle: {
		Identifier: SchaffTrendCycle, Family: "Doug Schaff",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* STC */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* MACD */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 3 /* PF */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	// ── don mak ───────────────────────────────────────────────────────────

	AdaptiveExponentialMovingAverage: {
		Identifier: AdaptiveExponentialMovingAverage, Family: "Don Mak",
		Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
			{Kind: 2 /* Omega */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* Alpha */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	InstantaneousSineWavePeriod: {
		Identifier: InstantaneousSineWavePeriod, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Period */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 2 /* Omega */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
			{Kind: 3 /* Velocity */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 4 /* Acceleration */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 5 /* Amplitude */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 6 /* Phase */, Shape: shape.Scalar, Role: CyclePhase, Pane: Own},
			{Kind: 7 /* DcLevel */, Shape: shape.Scalar, Role: Overlay, Pane: Price},
		},
	},

	PolynomialFitDerivative: {
		Identifier: PolynomialFitDerivative, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	MexicanHatWavelet: {
		Identifier: MexicanHatWavelet, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	SincWaveletBandpass: {
		Identifier: SincWaveletBandpass, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	ModifiedExponentialMovingAverage: {
		Identifier: ModifiedExponentialMovingAverage, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},

	VelocityCorrectedExponentialMovingAverage: {
		Identifier: VelocityCorrectedExponentialMovingAverage, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
		},
	},

	PolynomialForecast: {
		Identifier: PolynomialForecast, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Forecast, Pane: Price},
		},
	},

	ParabolicVertex: {
		Identifier: ParabolicVertex, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Reversal, Pane: Own},
		},
	},

	CubicVertex: {
		Identifier: CubicVertex, Family: "Don Mak",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* BarsToNearTurn */, Shape: shape.Scalar, Role: Reversal, Pane: Own},
			{Kind: 2 /* BarsToFarTurn */, Shape: shape.Scalar, Role: Reversal, Pane: Own},
		},
	},

	QuantumPriceLevels: {
		Identifier: QuantumPriceLevels, Family: "Raymond Lee",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Lambda */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* ReturnStdDev */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
			{Kind: 3 /* NormalizedMultipliers */, Shape: shape.Levels, Role: Distribution, Pane: Own},
			{Kind: 4 /* Resistances */, Shape: shape.Levels, Role: SupportResistance, Pane: Price},
			{Kind: 5 /* Supports */, Shape: shape.Levels, Role: SupportResistance, Pane: Price},
		},
	},

	MovingMiniMax: {
		Identifier: MovingMiniMax, Family: "Zurab Silagadze",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Up */, Shape: shape.Scalar, Role: Reversal, Pane: Own},
			{Kind: 2 /* Down */, Shape: shape.Scalar, Role: Reversal, Pane: Own},
			{Kind: 3 /* Resistances */, Shape: shape.Levels, Role: SupportResistance, Pane: Price},
			{Kind: 4 /* Supports */, Shape: shape.Levels, Role: SupportResistance, Pane: Price},
			{Kind: 5 /* UpDistribution */, Shape: shape.Polyline, Role: Distribution, Pane: Own},
			{Kind: 6 /* DownDistribution */, Shape: shape.Polyline, Role: Distribution, Pane: Own},
		},
	},

	// ── william blau ───────────────────────────────────────────────────────

	TrueStrengthIndex: {
		Identifier: TrueStrengthIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* TSI */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	ErgodicOscillator: {
		Identifier: ErgodicOscillator, Family: "William Blau",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Ergodic */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	MeanDeviationIndex: {
		Identifier: MeanDeviationIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* MDI */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	MacdIndex: {
		Identifier: MacdIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* MACDI */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	DoubleSmoothedMomenta: {
		Identifier: DoubleSmoothedMomenta, Family: "William Blau",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	CandlestickMomentumIndex: {
		Identifier: CandlestickMomentumIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* CMI */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	CandlestickStrengthIndex: {
		Identifier: CandlestickStrengthIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* CSI */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	StochasticMomentumIndex: {
		Identifier: StochasticMomentumIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* SMI */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	DoubleSmoothedStochastic: {
		Identifier: DoubleSmoothedStochastic, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* DSS */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	DirectionalTrendIndex: {
		Identifier: DirectionalTrendIndex, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* DTI */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
			{Kind: 2 /* Signal */, Shape: shape.Scalar, Role: Signal, Pane: Own},
		},
	},

	TickVolumeIndicator: {
		Identifier: TickVolumeIndicator, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	SlopeDivergenceTsiFilter: {
		Identifier: SlopeDivergenceTsiFilter, Family: "William Blau",
		Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: BoundedOscillator, Pane: Own},
		},
	},

	AdxTypeFilter: {
		Identifier: AdxTypeFilter, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},

	NonambiguousTrendFilter: {
		Identifier: NonambiguousTrendFilter, Family: "William Blau",
		Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
		Outputs: []OutputDescriptor{
			{Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
		},
	},
	// ── Lars von Thienen research ──
}
