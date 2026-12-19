"""Output of the MESA Stochastic indicator."""

from enum import IntEnum


class MesaStochasticOutput(IntEnum):
    """MESA Stochastic output kinds."""

    VALUE = 0
    """The smoothed stochastic value."""
