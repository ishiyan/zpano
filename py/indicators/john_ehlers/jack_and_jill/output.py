"""Output enumeration for Ehlers' Jack and Jill (JNJ) indicator."""

from enum import IntEnum


class JackAndJillOutput(IntEnum):
    """Describes the outputs of the Jack and Jill indicator."""

    JACK = 0
    """Closed-loop adaptive SuperSmoother line."""

    JILL = 1
    """Closed-loop contra-adaptive SuperSmoother line."""

    OSC = 2
    """Jack minus Jill trend oscillator."""

    BAND = 3
    """Envelope band spanned by Jack and Jill."""


Output = JackAndJillOutput
