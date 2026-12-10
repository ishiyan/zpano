package fourierseriesanalysis

import "math/big"

// coefficientCosine rounds the coefficient cosine once to binary64. Go's
// math.Cos may differ from the reference libm by an ulp; in the near-one
// bandwidth cosine that difference is amplified by the reciprocal square root.
// Supported coefficient angles are in [0, 6*pi/7], so no range reduction is needed.
// This high-precision Taylor evaluation runs only during construction.
func coefficientCosine(angle float64) float64 {
	const precision = 256
	x := (&big.Float{}).SetPrec(precision).SetFloat64(angle)
	xSquared := (&big.Float{}).SetPrec(precision).Mul(x, x)
	term := (&big.Float{}).SetPrec(precision).SetInt64(1)
	sum := (&big.Float{}).SetPrec(precision).SetInt64(1)
	divisor := (&big.Float{}).SetPrec(precision)
	for i := int64(1); i <= 48; i++ {
		divisor.SetInt64((2*i - 1) * (2 * i))
		term.Mul(term, xSquared)
		term.Quo(term, divisor)
		term.Neg(term)
		sum.Add(sum, term)
	}
	value, _ := sum.Float64()
	return value
}
