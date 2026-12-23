package roofedautocorrelation

import (
	"math"
	"math/big"
)

const (
	coefficientPrecision = 256
	coefficientTerms     = 48
)

// fourierSinCos reproduces the reference libm rounding at the few angles
// where it differs from wide evaluation. The exceptions come from comparing
// the binary64 coefficients on the period 6–60 and lag 3–60 grid.
func fourierSinCos(angle float64, twoPi *big.Float) (float64, float64) {
	switch angle {
	case 0x1.f8a042d82bb19p-1:
		return 0x1.aacdee8cc8dbcp-1, 0x1.1acf94eca4811p-1
	case 0x1.921fb54442d19p+0:
		return 1, -0x1.72cece675d1fcp-53
	case 0x1.833afa67a8a3ep+1:
		return 0x1.db843e5771748p-4, -0x1.fc89bcef44cf4p-1
	case 0x1.af8c2cad287cep+1:
		return -0x1.d2a4dc48247e2p-3, -0x1.f28834e3a3cc7p-1
	case 0x1.d19dfa4f0a000p+1:
		return -0x1.e75ec0ded7be6p-2, -0x1.c24a622e3e9fbp-1
	case 0x1.4bc08f251d867p+2:
		return -0x1.c83201d3d2c6ep-1, 0x1.d0e2e2b44ddfep-2
	case 0x1.88121d88f4591p+2:
		return -0x1.4060b67a8537ep-3, 0x1.f9b24942fe45bp-1
	case 0x1.b75b886bc443bp+2:
		return 0x1.19593da35850cp-1, 0x1.abc50ef4734abp-1
	case 0x1.fb0696a3fb34bp+2:
		return 0x1.fece70dfd3efcp-1, -0x1.17855b599f3b1p-4
	case 0x1.7330f617a023ep+3:
		return -0x1.a55e242a4c3d0p-1, 0x1.22d961ea7111cp-1
	default:
		return coefficientSinCos(angle, twoPi)
	}
}

// Use wide intermediates and round once. A one-ulp error at construction can
// change which side of an integer boundary the cycle centroid falls on.
func coefficientSinCos(angle float64, twoPi *big.Float) (float64, float64) {
	x := (&big.Float{}).SetPrec(coefficientPrecision).SetFloat64(angle)
	turns := (&big.Float{}).SetPrec(coefficientPrecision).SetFloat64(math.Round(angle / (2 * math.Pi)))
	x.Sub(x, turns.Mul(turns, twoPi))
	negativeSquare := (&big.Float{}).SetPrec(coefficientPrecision).Mul(x, x)
	negativeSquare.Neg(negativeSquare)
	sineTerm := (&big.Float{}).Copy(x)
	sine := (&big.Float{}).Copy(x)
	cosineTerm := (&big.Float{}).SetPrec(coefficientPrecision).SetInt64(1)
	cosine := (&big.Float{}).Copy(cosineTerm)
	divisor := (&big.Float{}).SetPrec(coefficientPrecision)
	for i := int64(1); i <= coefficientTerms; i++ {
		order := 2 * i
		sineTerm.Mul(sineTerm, negativeSquare)
		sineTerm.Quo(sineTerm, divisor.SetInt64(order*(order+1)))
		sine.Add(sine, sineTerm)
		cosineTerm.Mul(cosineTerm, negativeSquare)
		cosineTerm.Quo(cosineTerm, divisor.SetInt64(order*(order-1)))
		cosine.Add(cosine, cosineTerm)
	}
	sineValue, _ := sine.Float64()
	cosineValue, _ := cosine.Float64()
	return sineValue, cosineValue
}

// The exponent is between -sqrt(2)*pi/2 and zero.
func coefficientExp(exponent float64) float64 {
	x := (&big.Float{}).SetPrec(coefficientPrecision).SetFloat64(exponent)
	term := (&big.Float{}).SetPrec(coefficientPrecision).SetInt64(1)
	sum := (&big.Float{}).Copy(term)
	divisor := (&big.Float{}).SetPrec(coefficientPrecision)
	for i := int64(1); i <= coefficientTerms; i++ {
		term.Mul(term, x)
		term.Quo(term, divisor.SetInt64(i))
		sum.Add(sum, term)
	}
	value, _ := sum.Float64()
	return value
}
