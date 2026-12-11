"""Parameters for John Ehlers' FM Demodulator (FMD)."""

from dataclasses import dataclass


@dataclass
class FmDemodulatorParams:
    """Configuration of the smoother and fixed input mode."""

    period: int = 30
    """The smoother critical period; integer >= 1, default 30."""

    input_mode: str = 'close_open'
    """The fixed input contract: close_open (default) or close_difference."""


Params = FmDemodulatorParams


def default_params() -> FmDemodulatorParams:
    """Return Ehlers' thirty-bar smoother and paired-input defaults."""
    return FmDemodulatorParams()


def fm_demodulator_mnemonic(params: FmDemodulatorParams) -> str:
    """Build the FMD mnemonic, including a non-default input mode."""
    mode = '' if params.input_mode == 'close_open' else ',close_difference'
    return f'fmd({params.period}{mode})'
