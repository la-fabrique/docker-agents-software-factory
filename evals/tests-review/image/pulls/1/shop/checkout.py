FREE_SHIPPING_FROM = 5000
SHIPPING_COST = 500


def shipping_cost(total):
    if total >= FREE_SHIPPING_FROM:
        return 0
    return SHIPPING_COST


def apply_coupon(cart, code):
    if code == "SAVE10":
        cart["total"] -= cart["total"] // 10
        cart["coupon"] = code


def convert(amount, currency, rates):
    return round(amount * rates.get(currency))
