import math
import unittest

from py.cmd.ifres.main import _component
from py.indicators.core.frequency_response import Component


class TestIfres(unittest.TestCase):
    def test_component_gaps(self) -> None:
        source = Component(data=[0, math.nan, 1.25], min=-math.inf, max=math.inf)
        self.assertEqual(_component(source), {'data': [0, None, 1.25], 'min': None, 'max': None})
