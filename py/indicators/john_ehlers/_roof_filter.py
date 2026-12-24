"""Internal zero-seeded two-pole roofing filter for Ehlers indicators."""

import math

TWO_PI: float = 2.0 * math.pi
SQRT_TWO: float = math.sqrt(2.0)


def validate_real(value: object, name: str, minimum: float) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    try:
        number = float(value)
    except (ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real >= {minimum}") from error
    if not math.isfinite(number) or number < minimum:
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    return number


class RoofFilter:
    """Two-pole high-pass followed by two-pole SuperSmoother (Book Equation 3-3)."""

    def __init__(
        self, highpass_period: float, smoothing_period: float, *,
        swami: bool = False, highpass_angle_multiplier: float = 1.0,
    ) -> None:
        hp = validate_real(highpass_period, "highpass_period", 2.0 if swami else 5.0)
        lp = validate_real(smoothing_period, "smoothing_period", 2.0)
        if swami:
            if hp <= lp:
                raise ValueError("highpass_period must exceed smoothing_period")
            angle = highpass_angle_multiplier * SQRT_TWO * math.pi / hp
            if not 0.0 < angle < math.pi:
                raise ValueError("high-pass angle must be strictly between zero and pi")
            tangent = math.tan(angle / 2.0)
            alpha = 2.0 * tangent / (1.0 + tangent)
        else:
            angle = TWO_PI / (SQRT_TWO * hp)
            cosine = math.cos(angle)
            alpha = (cosine + math.sin(angle) - 1.0) / cosine
        pole = 1.0 - alpha
        stable_pole = abs(pole) < 1.0 if swami else 0.0 < pole < 1.0
        attenuation = math.exp(-SQRT_TWO * math.pi / lp)
        self.hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0)
        self.hp1 = 2.0 * pole
        self.hp2 = pole * pole
        self.ss2 = 2.0 * attenuation * math.cos(SQRT_TWO * math.pi / lp)
        self.ss3 = -attenuation * attenuation
        self.ss1 = 1.0 - self.ss2 - self.ss3
        if (
            not (stable_pole and 0.0 < attenuation < 1.0 and self.ss1 > 0.0)
            or not all(
                math.isfinite(coefficient)
                for coefficient in (
                    self.hp0,
                    self.hp1,
                    self.hp2,
                    self.ss1,
                    self.ss2,
                    self.ss3,
                )
            )
        ):
            raise ValueError("periods must produce finite resolvable stable coefficients")
        self.x1 = 0.0
        self.x2 = 0.0
        self.h1 = 0.0
        self.h2 = 0.0
        self.f1 = 0.0
        self.f2 = 0.0

    def reset(self) -> None:
        self.x1 = 0.0
        self.x2 = 0.0
        self.h1 = 0.0
        self.h2 = 0.0
        self.f1 = 0.0
        self.f2 = 0.0

    def candidate(self, price: float) -> tuple[float, float]:
        high = (
            self.hp0 * (price - 2.0 * self.x1 + self.x2)
            + self.hp1 * self.h1
            - self.hp2 * self.h2
        )
        filtered = self.smooth(high, self.h1, self.f1, self.f2)
        if not (math.isfinite(high) and math.isfinite(filtered)):
            raise ValueError("roofing arithmetic overflowed")
        return high, filtered

    def smooth(self, value: float, previous_value: float, output1: float, output2: float) -> float:
        """Apply the same coefficients used by the roofing stage."""
        return self.ss1 * (value + previous_value) / 2.0 + self.ss2 * output1 + self.ss3 * output2

    def commit(self, price: float, high: float, filtered: float) -> None:
        self.x2, self.x1 = self.x1, price
        self.h2, self.h1 = self.h1, high
        self.f2, self.f1 = self.f1, filtered
