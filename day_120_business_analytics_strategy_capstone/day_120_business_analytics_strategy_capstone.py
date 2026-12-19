#!/usr/bin/env python3
"""
Day 120: End-to-end Business Analytics & Strategy Capstone.
Integrates demand forecasting, product economics, inventory signals, and churn.
All input data is synthetic. No third-party packages are required.
"""

def main():
    # SKU, demand in the last three months, price, unit cost, stock, lead days,
    # active customers, and churned customers.
    products = [
        ("Alpha", 100, 110, 120, 50.0, 30.0, 260, 10, 800, 40),
        ("Beta", 80, 75, 90, 80.0, 52.0, 130, 14, 500, 30),
        ("Gamma", 40, 45, 44, 120.0, 90.0, 10, 8, 300, 18),
    ]
    rows = []
    total_revenue = total_gross_profit = total_forecast = 0.0
    total_active = total_churned = 0
    print("BUSINESS ANALYTICS & STRATEGY CAPSTONE")
    print("SKU     Forecast   Revenue   Gross profit  Margin  Stock cover  Churn  Recommendation")
    for (sku, m1, m2, m3, price, unit_cost, stock, lead, active, churned) in products:
        values = (m1, m2, m3, price, unit_cost, stock, lead, active, churned)
        if any(v < 0 for v in values) or price == 0 or active + churned == 0 or lead <= 0:
            raise ValueError(f"Invalid or incomplete input for SKU {sku}.")
        forecast = (m1 + m2 + m3) / 3.0
        revenue = forecast * price
        gross_profit = forecast * (price - unit_cost)
        margin = gross_profit / revenue * 100.0
        daily_demand = forecast / 30.0
        reorder_point = daily_demand * lead * 1.20  # 20% planning buffer, not a service-level model
        stock_cover = float("inf") if daily_demand == 0 else stock / daily_demand
        churn_rate = churned / (active + churned) * 100.0
        if stock <= reorder_point:
            action = "REORDER REVIEW"
        elif margin < 25:
            action = "MARGIN REVIEW"
        elif churn_rate > 5:
            action = "RETENTION REVIEW"
        else:
            action = "MONITOR"
        rows.append((sku, forecast, revenue, gross_profit, margin, stock_cover, churn_rate, action))
        total_forecast += forecast
        total_revenue += revenue
        total_gross_profit += gross_profit
        total_active += active
        total_churned += churned
        print(f"{sku:7s} {forecast:8.1f} {revenue:10.0f} {gross_profit:13.0f} {margin:7.1f}% {stock_cover:10.1f}d {churn_rate:5.1f}%  {action}")
    portfolio_margin = 0 if total_revenue == 0 else total_gross_profit / total_revenue * 100
    portfolio_churn = total_churned / (total_active + total_churned) * 100
    print("\nPORTFOLIO SUMMARY")
    print(f"Forecast demand: {total_forecast:.1f} units")
    print(f"Forecast revenue: {total_revenue:,.0f}")
    print(f"Forecast gross profit: {total_gross_profit:,.0f}")
    print(f"Weighted gross margin: {portfolio_margin:.2f}%")
    print(f"Customer churn rate: {portfolio_churn:.2f}%")
    print("Management focus: review Gamma replenishment, investigate Beta/Gamma retention, and monitor Alpha.")
    print("Before execution: validate actual orders, inventory position, cost definitions, and churn cohort dates.")

if __name__ == "__main__":
    main()
