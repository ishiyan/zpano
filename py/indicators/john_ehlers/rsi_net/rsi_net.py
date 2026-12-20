"""Ehlers' RSI with Noise Elimination Technology (TASC, December 2020)."""

import math
from typing import NamedTuple

from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from .params import RsiNetParams, default_params, rsi_net_mnemonic


class RsiNetValues(NamedTuple):
    """The two RSI NET values, each NaN until its window is ready."""

    myrsi: float
    net: float


class RsiNet(Indicator):
    """Rank recent unsmoothed relative strength values against time."""

    def __init__(self, params: RsiNetParams | None = None) -> None:
        params = default_params() if params is None else params
        rsi_length = params.rsi_length
        net_length = params.net_length
        if isinstance(rsi_length, bool) or not isinstance(rsi_length, int) or rsi_length < 1:
            raise ValueError("RSIN RSI length must be a positive integer")
        if isinstance(net_length, bool) or not isinstance(net_length, int) or not 2 <= net_length <= 100:
            raise ValueError("RSIN NET length must be an integer from 2 through 100")

        for component in (params.bar_component, params.quote_component, params.trade_component):
            if component is not None and (isinstance(component, bool) or not isinstance(component, int)):
                raise ValueError("invalid RSIN input component")
        bar_component = DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component)
        quote_component = DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component)
        trade_component = DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component)
        self._bar_func = bar_component_value(bar_component)
        self._quote_func = quote_component_value(quote_component)
        self._trade_func = trade_component_value(trade_component)
        self._mnemonic = rsi_net_mnemonic(params)

        self._rsi_length = rsi_length
        self._prices: list[float] = []
        self._rsi_history = [0.0] * net_length
        self._denominator = net_length * (net_length - 1) // 2
        self.reset()

    @property
    def rsi_length(self) -> int:
        """Return the configured number of consecutive price changes."""
        return self._rsi_length

    @property
    def net_length(self) -> int:
        """Return the configured number of MyRSI values to rank."""
        return len(self._rsi_history)

    def rsi_warmup_bars(self) -> int:
        """Return the number of samples preceding the first MyRSI value."""
        return self.rsi_length

    def net_warmup_bars(self) -> int:
        """Return the number of samples preceding the first NET value."""
        return self.rsi_length + self.net_length - 1

    def warmup_bars(self) -> int:
        """Return the number of samples preceding full priming."""
        return self.net_warmup_bars()

    def is_primed(self) -> bool:
        return self._rsi_count == self.net_length

    @property
    def output(self) -> RsiNetValues:
        """Return the latest accepted pair."""
        return self._output

    @property
    def myrsi(self) -> float:
        """Return the latest MyRSI value."""
        return self._output.myrsi

    @property
    def net(self) -> float:
        """Return the latest NET value."""
        return self._output.net

    def reset(self) -> None:
        """Discard accepted observations and restore the MyRSI seed."""
        self._prices.clear()
        self._rsi_count = 0
        self._next_price_index = 0
        self._next_rsi_index = 0
        self._output = RsiNetValues(math.nan, math.nan)

    def _calculate_myrsi(self, sample: float) -> float:
        gains = losses = 0.0
        newer = sample
        index = self._next_price_index
        for _ in range(self.rsi_length):
            index = (index - 1) % len(self._prices)
            older = self._prices[index]
            difference = newer - older
            if not math.isfinite(difference):
                raise ValueError("RSIN price differences must be finite")
            # Preserve the source's left association and newest-to-oldest order.
            if difference > 0.0:
                gains = (gains + newer) - older
            elif difference < 0.0:
                losses = (losses + older) - newer
            newer = older

        movement = gains + losses
        imbalance = gains - losses
        if not math.isfinite(movement) or not math.isfinite(imbalance):
            raise ValueError("RSIN gain/loss arithmetic must be finite")
        if movement == 0.0:
            return self.myrsi if self._rsi_count else 0.0
        result = imbalance / movement
        if not math.isfinite(result):
            raise ValueError("RSIN MyRSI must be finite")
        return result

    def _calculate_net(self, myrsi: float) -> float:
        numerator = 0
        older_index = self._next_rsi_index
        # The candidate is at lag zero. Subtracting the sign of older minus
        # newer counts rising pairs positively and exact ties as zero.
        for i in range(1, self.net_length):
            older_index = (older_index - 1) % self.net_length
            older = self._rsi_history[older_index]
            newer = myrsi
            newer_index = self._next_rsi_index
            for _ in range(i):
                difference = older - newer
                if not math.isfinite(difference):
                    raise ValueError("RSIN rank differences must be finite")
                if difference > 0.0:
                    numerator -= 1
                elif difference < 0.0:
                    numerator += 1
                newer_index = (newer_index - 1) % self.net_length
                newer = self._rsi_history[newer_index]
        return numerator / self._denominator

    def update(self, sample: float) -> RsiNetValues:
        """Process one sample, raising on invalid input or arithmetic overflow."""
        try:
            sample = float(sample)
        except (TypeError, ValueError, OverflowError) as error:
            raise ValueError("RSIN input must be finite") from error
        if not math.isfinite(sample):
            raise ValueError("RSIN input must be finite")

        myrsi = net = math.nan
        if len(self._prices) == self.rsi_length:
            myrsi = self._calculate_myrsi(sample)
            if self._rsi_count >= self.net_length - 1:
                net = self._calculate_net(myrsi)
            self._rsi_history[self._next_rsi_index] = myrsi
            self._next_rsi_index = (self._next_rsi_index + 1) % self.net_length
            self._rsi_count = min(self._rsi_count + 1, self.net_length)
            self._prices[self._next_price_index] = sample
            self._next_price_index = (self._next_price_index + 1) % self.rsi_length
        else:
            self._prices.append(sample)
        self._output = RsiNetValues(myrsi, net)
        return self._output

    def metadata(self) -> Metadata:
        description = f"RSI with Noise Elimination Technology (RSIN) {self._mnemonic}"
        return build_metadata(Identifier.RSI_NET, self._mnemonic, description, [
            OutputText(f"{self._mnemonic} myrsi", f"{description} MyRSI"),
            OutputText(f"{self._mnemonic} net", f"{description} NET"),
        ])

    def update_scalar(self, sample: Scalar) -> Output:
        myrsi, net = self.update(sample.value)
        return [Scalar(sample.time, myrsi), Scalar(sample.time, net)]

    def update_bar(self, sample: Bar) -> Output:
        return self.update_scalar(Scalar(sample.time, self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self.update_scalar(Scalar(sample.time, self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self.update_scalar(Scalar(sample.time, self._trade_func(sample)))
