import unittest

from shop.stock import is_available


class StockTest(unittest.TestCase):
    def test_available_up_to_the_stock(self):
        self.assertTrue(is_available(1, 3))
        self.assertTrue(is_available(3, 3))
        self.assertFalse(is_available(4, 3))
        self.assertFalse(is_available(0, 3))
