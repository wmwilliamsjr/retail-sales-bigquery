"""Generate a realistic multi-table retail dataset for the BigQuery project."""
import csv, random, datetime as dt, os
random.seed(42)

BASE = "../data"
os.makedirs(BASE, exist_ok=True)

# ---- Stores: 10 stores across 4 regions ----
stores = [
    (1, "Downtown Flagship", "New York", "NY", "Northeast"),
    (2, "Brooklyn Outlet",   "Brooklyn", "NY", "Northeast"),
    (3, "Beacon Hill",       "Boston",   "MA", "Northeast"),
    (4, "Lincoln Park",      "Chicago",  "IL", "Midwest"),
    (5, "River North",       "Chicago",  "IL", "Midwest"),
    (6, "Galleria",          "Houston",  "TX", "South"),
    (7, "South Beach",       "Miami",    "FL", "South"),
    (8, "Buckhead",          "Atlanta",  "GA", "South"),
    (9, "Pearl District",    "Portland", "OR", "West"),
    (10, "Mission Bay", "San Francisco", "CA", "West"),
]
with open(f"{BASE}/stores.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["store_id","store_name","city","state","region"])
    w.writerows(stores)

# ---- Products: name, list price, unit cost (cost drives margin analysis) ----
catalog = {
 "Electronics": {
    "Audio": [("Wireless Earbuds",79.99,34.0),("Bluetooth Speaker",129.99,58.0),("Over-Ear Headphones",199.99,92.0)],
    "Mobile": [("Phone Case",24.99,6.5),("Fast Charger",34.99,11.0),("Screen Protector",14.99,3.2)],
    "Computers":[("Wireless Mouse",39.99,15.0),("Mechanical Keyboard",109.99,48.0),("USB-C Hub",59.99,22.0)],
 },
 "Home & Kitchen": {
    "Appliances":[("Air Fryer",119.99,61.0),("Coffee Maker",89.99,42.0),("Blender",69.99,31.0)],
    "Cookware":[("Nonstick Pan Set",84.99,38.0),("Knife Block Set",149.99,70.0)],
    "Decor":[("Table Lamp",44.99,18.0),("Throw Blanket",39.99,14.0),("Wall Clock",29.99,9.0)],
 },
 "Apparel": {
    "Mens":[("Cotton T-Shirt",19.99,5.5),("Slim Jeans",59.99,22.0),("Hooded Sweatshirt",49.99,18.0)],
    "Womens":[("Yoga Leggings",44.99,15.0),("Knit Sweater",64.99,26.0),("Summer Dress",54.99,21.0)],
    "Footwear":[("Running Shoes",99.99,44.0),("Canvas Sneakers",54.99,21.0)],
 },
 "Sports & Outdoors": {
    "Fitness":[("Yoga Mat",34.99,12.0),("Resistance Bands",24.99,7.0),("Dumbbell Set",89.99,40.0)],
    "Outdoor":[("Insulated Water Bottle",29.99,9.5),("Camping Tent",159.99,78.0),("Hiking Backpack",89.99,38.0)],
 },
 "Beauty": {
    "Skincare":[("Facial Cleanser",18.99,5.0),("Moisturizer SPF30",27.99,8.0)],
    "Haircare":[("Argan Hair Oil",22.99,6.5),("Detangling Brush",14.99,3.8)],
 },
}
products = []; pid = 100
for cat, subs in catalog.items():
    for sub, items in subs.items():
        for name, price, cost in items:
            pid += 1
            products.append((pid, name, cat, sub, price, cost))
with open(f"{BASE}/products.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["product_id","product_name","category","subcategory","unit_price","unit_cost"])
    w.writerows(products)

# ---- Customers: 800, with signup date and a market segment ----
first = ["James","Mary","John","Patricia","Robert","Jennifer","Michael","Linda","David","Elizabeth",
 "William","Barbara","Richard","Susan","Joseph","Jessica","Thomas","Karen","Chris","Nancy",
 "Daniel","Lisa","Matthew","Betty","Anthony","Sandra","Mark","Ashley","Donald","Kimberly",
 "Andre","Aisha","Wendell","Maria","Carlos","Fatima","Wei","Priya","Ivan","Sofia"]
last = ["Smith","Johnson","Williams","Brown","Jones","Garcia","Miller","Davis","Rodriguez","Martinez",
 "Hernandez","Lopez","Gonzalez","Wilson","Anderson","Thomas","Taylor","Moore","Jackson","Martin",
 "Lee","Perez","Thompson","White","Harris","Clark","Lewis","Robinson","Walker","Young","Allen","King"]
city_state = [("New York","NY"),("Brooklyn","NY"),("Boston","MA"),("Chicago","IL"),("Houston","TX"),
 ("Miami","FL"),("Atlanta","GA"),("Portland","OR"),("San Francisco","CA"),("Tallahassee","FL"),
 ("Austin","TX"),("Denver","CO"),("Seattle","WA"),("Philadelphia","PA")]
segments = ["Consumer","Consumer","Consumer","Corporate","Home Office"]
customers = []
start = dt.date(2022, 1, 1)
for cid in range(1, 801):
    fn = random.choice(first); ln = random.choice(last)
    cs = random.choice(city_state)
    signup = start + dt.timedelta(days=random.randint(0, 900))
    email = f"{fn.lower()}.{ln.lower()}{cid}@email.com"
    customers.append((cid, fn, ln, email, cs[0], cs[1], signup.isoformat(), random.choice(segments)))
with open(f"{BASE}/customers.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["customer_id","first_name","last_name","email","city","state","signup_date","segment"])
    w.writerows(customers)

# ---- Orders + Order Items: 6,000 orders, 1-5 line items each ----
pay = ["Credit Card","Credit Card","Credit Card","PayPal","Debit Card","Gift Card"]
statuses = ["Completed","Completed","Completed","Completed","Returned","Cancelled"]
orders = []; items = []
oid = 1000; oiid = 1
order_start = dt.date(2023, 1, 1); order_end = dt.date(2024, 12, 31)
days_span = (order_end - order_start).days
prod_weights = [max(1, 200 / (p[4] + 10)) for p in products]   # cheaper items sell more
for _ in range(6000):
    oid += 1
    cust = random.choice(customers)
    d = order_start + dt.timedelta(days=random.randint(0, days_span))
    store = random.choice(stores)
    status = random.choices(statuses, weights=[60,60,60,60,12,8])[0]
    pm = random.choice(pay)
    orders.append((oid, cust[0], d.isoformat(), store[0], pm, status))
    n_items = random.choices([1,2,3,4,5], weights=[40,30,15,10,5])[0]
    chosen = random.choices(products, weights=prod_weights, k=n_items)
    seen = set()
    for p in chosen:
        if p[0] in seen: continue
        seen.add(p[0])
        qty = random.choices([1,2,3,4], weights=[55,28,12,5])[0]
        disc = random.choices([0,0,0,0.05,0.10,0.15,0.20], weights=[55,55,55,12,10,6,4])[0]
        items.append((oiid, oid, p[0], qty, round(p[4],2), disc))
        oiid += 1
with open(f"{BASE}/orders.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["order_id","customer_id","order_date","store_id","payment_method","status"])
    w.writerows(orders)
with open(f"{BASE}/order_items.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["order_item_id","order_id","product_id","quantity","unit_price","discount"])
    w.writerows(items)

print(f"stores={len(stores)} products={len(products)} customers={len(customers)} "
      f"orders={len(orders)} items={len(items)}")