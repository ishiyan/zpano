"""Output enumeration for Ehlers' Quotient Transform (QUOTR) indicator."""

from enum import IntEnum


class QuotientTransformOutput(IntEnum):
    """Describes the outputs of the Quotient Transform indicator."""

    VALUE = 0
    """The bounded Quotient Transform oscillator value in [-1, 1]."""


Output = QuotientTransformOutput
