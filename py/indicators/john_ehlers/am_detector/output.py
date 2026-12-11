"""AM Detector output enumeration."""

from enum import IntEnum


class AmDetectorOutput(IntEnum):
    """Describes the single scalar output of AMD."""

    VALUE = 0
    """The smoothed amplitude envelope in price units."""


Output = AmDetectorOutput
