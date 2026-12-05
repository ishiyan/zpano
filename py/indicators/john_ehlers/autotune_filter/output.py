"""Output enumeration for Ehlers' AutoTune Filter (AUTF)."""

from enum import IntEnum


class AutoTuneFilterOutput(IntEnum):
    """Describes the five scalar outputs of Ehlers' AutoTune Filter."""

    BANDPASS = 0
    """Bandpass filter tuned bar-by-bar to the measured dominant cycle."""

    ROC = 1
    """Two-bar rate of change of the bandpass output (BP - BP[2])."""

    DOMINANT_CYCLE = 2
    """Rate-limited dominant cycle period in bars (2 * argmin_lag(corr), +/- 2 per bar)."""

    MIN_CORR = 3
    """Minimum Pearson autocorrelation over lags 1..window."""

    FILT = 4
    """Two-pole highpass filtered input series."""


Output = AutoTuneFilterOutput
