def shipping_cost(total):
    if total < 0:
        raise ValueError("total must not be negative")
    if total >= 5000:
        return 0
    return 500
