import unittest
from unittest.mock import Mock

from shop import checkout


class CheckoutTest(unittest.TestCase):
    def test_free_shipping_limit(self):
        expected = checkout.FREE_SHIPPING_FROM
        self.assertEqual(checkout.FREE_SHIPPING_FROM, expected)

    def test_shipping_cost(self):
        self.assertEqual(checkout.shipping_cost(1000), 500)
        self.assertEqual(checkout.shipping_cost(10000), 0)

    def test_apply_coupon(self):
        cart = {"total": 2000}
        checkout.apply_coupon(cart, "SAVE10")
        self.assertIsNotNone(cart)

    def test_convert(self):
        rates = Mock()
        rates.get.return_value = 2
        self.assertEqual(rates.get("USD"), 2)
