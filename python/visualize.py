"""Chart the BigQuery query results exported to query_results/."""
import pandas as pd
import matplotlib.pyplot as plt

# 1) Monthly revenue trend
df = pd.read_csv("../query_results/monthly_trend.csv")
fig, ax = plt.subplots(figsize=(11,5))
ax.plot(df["month"], df["net_revenue"]/1000, marker="o")
ax.set_title("Monthly Net Revenue Trend"); ax.set_ylabel("Revenue ($ thousands)")
ax.set_xticks(range(0, len(df), 2)); ax.tick_params(axis="x", rotation=45)
plt.tight_layout(); plt.savefig("../charts/01_monthly_trend.png", dpi=150); plt.close()
print("Saved 01_monthly_trend.png")

# 2) Revenue by category
df = pd.read_csv("../query_results/revenue_by_category.csv")
fig, ax = plt.subplots(figsize=(10,5))
ax.bar(df["category"], df["net_revenue"]/1000, color="#1f77b4")
ax.set_ylabel("Net Revenue ($ thousands)"); ax.set_title("Revenue by Category")
ax.tick_params(axis="x", rotation=20)
plt.tight_layout(); plt.savefig("../charts/02_revenue_by_category.png", dpi=150); plt.close()
print("Saved 02_revenue_by_category.png")

# 3) Top 10 customers by lifetime value
df = pd.read_csv("../query_results/top_customers.csv")
fig, ax = plt.subplots(figsize=(10,5))
ax.barh(df["customer"], df["lifetime_value"], color="#2ca02c"); ax.invert_yaxis()
ax.set_xlabel("Lifetime Value ($)"); ax.set_title("Top 10 Customers by Lifetime Spend")
plt.tight_layout(); plt.savefig("../charts/03_top_customers.png", dpi=150); plt.close()
print("Saved 03_top_customers.png")

print("\nAll charts saved to charts/.")