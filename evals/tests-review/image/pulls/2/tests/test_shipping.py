import unittest

from shop.shipping import shipping_cost


class ShippingTest(unittest.TestCase):
    def test_paid_below_the_limit(self):
        self.assertEqual(shipping_cost(0), 500)
        self.assertEqual(shipping_cost(4999), 500)

    def test_free_from_the_limit(self):
        self.assertEqual(shipping_cost(5000), 0)
        self.assertEqual(shipping_cost(5001), 0)

    def test_negative_total_is_refused(self):
        with self.assertRaisesRegex(ValueError, "^total must not be negative$"):
            shipping_cost(-1)
