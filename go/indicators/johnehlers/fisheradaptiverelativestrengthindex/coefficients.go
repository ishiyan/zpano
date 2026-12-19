package fisheradaptiverelativestrengthindex

import (
	"math"
	"math/big"
)

const (
	coefficientPrecision = 256
	coefficientTerms     = 48
)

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
