// Package rooffilter provides Ehlers' zero-seeded two-pole roofing stage.
package rooffilter

import (
	"errors"
	"math"
)

const (
	twoPi   = 2.0 * math.Pi
	sqrtTwo = math.Sqrt2
)

// Filter applies a zero-seeded, two-pole high-pass and SuperSmoother.
type Filter struct {
	hp0 float64
	hp1 float64
	hp2 float64
	ss1 float64
	ss2 float64
	ss3 float64
	x1  float64
	x2  float64
	h1  float64
	h2  float64
	f1  float64
	f2  float64
}

// New validates the periods and constructs a roofing filter.
func New(highpassPeriod, smoothingPeriod float64) (Filter, error) {
	if !isFiniteFloat(highpassPeriod) || highpassPeriod < 5.0 {
		return Filter{}, errors.New("highpassPeriod must be a finite real >= 5.0")
	}
	if !isFiniteFloat(smoothingPeriod) || smoothingPeriod < 2.0 {
		return Filter{}, errors.New("smoothingPeriod must be a finite real >= 2.0")
	}

	angle := twoPi / (sqrtTwo * highpassPeriod)
	cosine := math.Cos(angle)
	alpha := (cosine + math.Sin(angle) - 1.0) / cosine
	return newWithAlpha(alpha, sqrtTwo*math.Pi/smoothingPeriod, false)
}

// NewSwami uses the book's half-angle coefficients and admits stable negative poles.
func NewSwami(highpassPeriod, smoothingPeriod float64) (Filter, error) {
	return newSwami(highpassPeriod, smoothingPeriod, 1.0)
}

// NewSwamiConvolution uses Listing 13-1's doubled high-pass angle.
func NewSwamiConvolution(highpassPeriod, smoothingPeriod float64) (Filter, error) {
	return newSwami(highpassPeriod, smoothingPeriod, 2.0)
}

func newSwami(highpassPeriod, smoothingPeriod, highpassAngleMultiplier float64) (Filter, error) {
	if !isFiniteFloat(highpassPeriod) || !isFiniteFloat(smoothingPeriod) ||
		smoothingPeriod < 2.0 || highpassPeriod <= smoothingPeriod {
		return Filter{}, errors.New("require finite highpassPeriod > smoothingPeriod >= 2")
	}
	squareRootTwo := math.Sqrt2
	angle := highpassAngleMultiplier * squareRootTwo * math.Pi / highpassPeriod
	if !(angle > 0 && angle < math.Pi) {
		return Filter{}, errors.New("high-pass angle must be strictly between zero and pi")
	}
	tangent := math.Tan(angle / 2)
	alpha := 2 * tangent / (1 + tangent)
	return newWithAlpha(alpha, squareRootTwo*math.Pi/smoothingPeriod, true)
}

func newWithAlpha(alpha, smoothingAngle float64, swami bool) (Filter, error) {
	pole := 1.0 - alpha
	attenuation := math.Exp(-smoothingAngle)
	hp0 := (1.0 - alpha/2.0) * (1.0 - alpha/2.0)
	hp1 := 2.0 * pole
	hp2 := pole * pole
	ss2 := 2.0 * attenuation * math.Cos(smoothingAngle)
	ss3 := -attenuation * attenuation
	ss1 := 1.0 - ss2 - ss3

	stablePole := pole > 0.0 && pole < 1.0
	if swami {
		stablePole = math.Abs(pole) < 1.0
	}
	if !(stablePole && attenuation > 0.0 && attenuation < 1.0 && ss1 > 0.0) ||
		!isFiniteFloat(hp0) || !isFiniteFloat(hp1) || !isFiniteFloat(hp2) ||
		!isFiniteFloat(ss1) || !isFiniteFloat(ss2) || !isFiniteFloat(ss3) {
		return Filter{}, errors.New("periods must produce finite resolvable stable coefficients")
	}

	return Filter{
		hp0: hp0,
		hp1: hp1,
		hp2: hp2,
		ss1: ss1,
		ss2: ss2,
		ss3: ss3,
	}, nil
}

// Reset restores zero prehistory.
func (s *Filter) Reset() {
	s.x1 = 0.0
	s.x2 = 0.0
	s.h1 = 0.0
	s.h2 = 0.0
	s.f1 = 0.0
	s.f2 = 0.0
}

// Candidate computes the next high-pass and roofing values.
func (s *Filter) Candidate(price float64) (float64, float64, error) {
	high := float64(float64(s.hp0*(price-float64(2.0*s.x1)+s.x2))+float64(s.hp1*s.h1)) - float64(s.hp2*s.h2)
	filtered := s.Smooth(high, s.h1, s.f1, s.f2)
	if !isFiniteFloat(high) || !isFiniteFloat(filtered) {
		return 0.0, 0.0, errors.New("roofing arithmetic overflowed")
	}
	return high, filtered, nil
}

// Smooth applies the same coefficients used by the roofing stage.
func (s *Filter) Smooth(value, previousValue, output1, output2 float64) float64 {
	return float64(float64(s.ss1*(value+previousValue)/2.0)+float64(s.ss2*output1)) + float64(s.ss3*output2)
}

// HighPass returns the latest committed high-pass value.
func (s *Filter) HighPass() float64 { return s.h1 }

// Filtered returns the latest committed roofing value.
func (s *Filter) Filtered() float64 { return s.f1 }

// Commit advances the roofing histories with a successful candidate.
func (s *Filter) Commit(price, high, filtered float64) {
	s.x2 = s.x1
	s.x1 = price
	s.h2 = s.h1
	s.h1 = high
	s.f2 = s.f1
	s.f1 = filtered
}

func isFiniteFloat(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}
