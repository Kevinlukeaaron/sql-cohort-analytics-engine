import random
import csv
from datetime import datetime, timedelta
from pathlib import Path

random.seed(42)

OUT = Path("data/raw")
OUT.mkdir(parents=True, exist_ok=True)

N_CUSTOMERS = 4000
N_PRODUCTS = 250
START_DATE = datetime(2024, 1, 1)
END_DATE   = datetime(2025, 12, 1)

channels = ["organic", "paid_search", "social", "referral", "email"]
countries = ["UK", "UK", "UK", "UK", "IE", "FR"]  # mostly UK
cities_uk = ["London", "Manchester", "Birmingham", "Leeds", "Bristol", "Liverpool"]
categories = ["apparel", "electronics", "home", "beauty", "sports", "grocery"]

def rand_ts(start, end):
    delta = end - start
    return start + timedelta(seconds=random.randint(0, int(delta.total_seconds())))

# --- customers ---
customers = []
for cid in range(1, N_CUSTOMERS + 1):
    signup = rand_ts(START_DATE, END_DATE)
    country = random.choice(countries)
    city = random.choice(cities_uk) if country == "UK" else random.choice(["Dublin", "Paris"])
    ch = random.choices(channels, weights=[40, 25, 15, 10, 10])[0]
    customers.append({
        "customer_id": cid,
        "email": f"user{cid}@example.com",
        "first_name": f"F{cid}",
        "last_name": f"L{cid}",
        "signup_ts": signup.strftime("%Y-%m-%d %H:%M:%S"),
        "country": country,
        "city": city,
        "acquisition_channel": ch
    })

# --- products ---
products = []
for pid in range(1, N_PRODUCTS + 1):
    cat = random.choice(categories)
    base = {
        "grocery": (2, 15),
        "beauty": (8, 60),
        "apparel": (10, 120),
        "home": (15, 200),
        "sports": (12, 180),
        "electronics": (30, 600)
    }[cat]
    price = round(random.uniform(*base), 2)
    products.append({
        "product_id": pid,
        "sku": f"SKU{pid:05d}",
        "product_name": f"{cat.capitalize()} Item {pid}",
        "category": cat,
        "unit_price": f"{price:.2f}"
    })

# --- orders / items / transactions ---
orders = []
items = []
txs = []

order_id = 1
order_item_id = 1
tx_id = 1

# retention + purchase behavior:
# - higher chance to purchase soon after signup
# - some customers become repeat buyers
for c in customers:
    signup = datetime.strptime(c["signup_ts"], "%Y-%m-%d %H:%M:%S")
    # decide if customer ever buys
    ever_buys = random.random() < 0.72
    if not ever_buys:
        continue

    # customer "value tier"
    tier = random.choices(["low", "mid", "high"], weights=[60, 30, 10])[0]
    n_orders = {"low": random.randint(1, 3), "mid": random.randint(2, 6), "high": random.randint(5, 14)}[tier]

    last_order_ts = signup
    for _ in range(n_orders):
        # time between orders grows; churny customers stop early
        gap_days = int(random.expovariate(1/25)) + 1  # avg ~25 days
        last_order_ts = last_order_ts + timedelta(days=gap_days)
        if last_order_ts > END_DATE:
            break

        status = random.choices(["completed", "completed", "completed", "refunded", "cancelled"], weights=[85,5,5,3,2])[0]
        orders.append({
            "order_id": order_id,
            "customer_id": c["customer_id"],
            "order_ts": last_order_ts.strftime("%Y-%m-%d %H:%M:%S"),
            "order_status": status,
            "currency": "GBP"
        })

        # items
        n_items = random.choices([1,2,3,4], weights=[55,25,15,5])[0]
        order_total = 0.0
        for _i in range(n_items):
            p = random.choice(products)
            qty = random.choices([1,2,3], weights=[75,20,5])[0]
            unit_price = float(p["unit_price"])
            disc = 0.0
            if random.random() < 0.18:
                disc = round(unit_price * random.uniform(0.05, 0.25), 2)

            line = qty * max(unit_price - disc, 0)
            order_total += line

            items.append({
                "order_item_id": order_item_id,
                "order_id": order_id,
                "product_id": p["product_id"],
                "quantity": qty,
                "unit_price": f"{unit_price:.2f}",
                "discount": f"{disc:.2f}"
            })
            order_item_id += 1

        order_total = round(order_total, 2)
        pm = random.choices(["card", "paypal", "apple_pay"], weights=[75, 15, 10])[0]

        # transaction records
        if status == "completed":
            txs.append({
                "transaction_id": tx_id,
                "order_id": order_id,
                "customer_id": c["customer_id"],
                "transaction_ts": last_order_ts.strftime("%Y-%m-%d %H:%M:%S"),
                "amount": f"{order_total:.2f}",
                "tx_type": "charge",
                "payment_method": pm
            })
            tx_id += 1
        elif status == "refunded":
            # charge then refund
            txs.append({
                "transaction_id": tx_id,
                "order_id": order_id,
                "customer_id": c["customer_id"],
                "transaction_ts": last_order_ts.strftime("%Y-%m-%d %H:%M:%S"),
                "amount": f"{order_total:.2f}",
                "tx_type": "charge",
                "payment_method": pm
            }); tx_id += 1
            txs.append({
                "transaction_id": tx_id,
                "order_id": order_id,
                "customer_id": c["customer_id"],
                "transaction_ts": (last_order_ts + timedelta(days=random.randint(1,14))).strftime("%Y-%m-%d %H:%M:%S"),
                "amount": f"{-order_total:.2f}",
                "tx_type": "refund",
                "payment_method": pm
            }); tx_id += 1
        else:
            # cancelled: no transaction
            pass

        order_id += 1

def write_csv(path, rows, fieldnames):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fieldnames)
        w.writeheader()
        w.writerows(rows)

write_csv(OUT/"customers.csv", customers, list(customers[0].keys()))
write_csv(OUT/"products.csv", products, list(products[0].keys()))
write_csv(OUT/"orders.csv", orders, list(orders[0].keys()))
write_csv(OUT/"order_items.csv", items, list(items[0].keys()))
write_csv(OUT/"transactions.csv", txs, list(txs[0].keys()))

print("Wrote:", OUT/"customers.csv", OUT/"products.csv", OUT/"orders.csv", OUT/"order_items.csv", OUT/"transactions.csv")
print("Rows:", len(customers), len(products), len(orders), len(items), len(txs))
