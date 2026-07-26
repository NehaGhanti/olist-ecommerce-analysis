# Olist Brazilian E-Commerce Analysis

## Problem Statement

Olist is a Brazilian e-commerce platform connecting small businesses to major marketplaces. This project analyzes ~100,000 orders placed between 2016 and 2018 to uncover revenue trends, customer retention patterns, delivery performance, and seller/payment behavior — with the goal of identifying actionable opportunities to grow revenue and improve customer experience.

## Tools Used

- **Microsoft SQL Server (T-SQL)** — data modeling, cleaning, and analysis via SSMS
- **Power BI Desktop** — interactive dashboard and visualization

## Data

**Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle)

9 relational tables covering orders, customers, order items, payments, reviews, products, sellers, geolocation, and product category translations. Loaded into SQL Server across 8 tables (~99,000 orders, ~99,000 customers, ~3,000 sellers).

## Approach

1. Imported and cleaned 8 linked CSV files into a SQL Server relational database using SSMS's Import Flat File wizard, resolving data type mismatches (e.g., oversized zip codes, nullable geolocation fields) along the way.
2. Wrote 6 T-SQL business queries using joins, CTEs, window functions (`ROW_NUMBER`, `LAG`), and conditional aggregation to answer specific business questions.
3. Connected Power BI directly to SQL Server and built a 3-page interactive dashboard, including a custom DAX-derived `YearMonth` column for accurate chronological trending and a `DeliveryDelay` calculated column.

## Key Insights

- **Revenue grew steadily** from late 2016 through 2018, peaking around November 2017 (~₹1.01M in monthly revenue) — likely driven by Black Friday seasonality.
- **Health & beauty and watches/gifts** are the top two revenue-generating categories, but cancellation rates vary sharply by category — musical instruments show a cancellation rate over **4x higher** than top-performing categories like health & beauty.
- **Only 3.04% of customers ever place a second order.** Among those who do, the average gap between the first and second order is **80 days** — pointing to a critical 60–90 day window for re-engagement campaigns.
- **Review scores vary meaningfully by state independent of delivery timing** — some states report lower satisfaction (e.g., RR at 3.61 average) even when deliveries arrive on schedule, suggesting factors beyond logistics affect customer sentiment.
- **Credit card is the dominant payment method** (~74% of orders, with an average of 3.5 installments per order), while **voucher payments show a notably higher cancellation rate** (2.97% vs. ~0.5% for other payment types) — a possible signal for checkout friction or misuse.
- **Top-performing sellers by revenue also maintain strong review scores** (4.0+), showing that scale and quality aren't mutually exclusive on the platform.

## Business Recommendations

1. **Invest in post-purchase re-engagement** (email campaigns, loyalty incentives) targeted at the 60–90 day mark after a customer's first order, where the data shows the highest likelihood of a repeat purchase.
2. **Review return/cancellation policies for high-cancellation categories** like musical instruments and small appliances, where rates are disproportionately high relative to top categories.
3. **Investigate regional satisfaction drivers beyond delivery time** in lower-scoring states, since delivery speed alone doesn't explain the review score gap.
4. **Audit the voucher payment flow** for friction or fraud given its elevated cancellation rate relative to other payment types.

## Dashboard

The dashboard includes 3 pages:

1. **Executive Overview** — revenue trend, order volume, top categories, core KPIs
2. **Customer & Retention** — repeat purchase rate, review scores and customer distribution by state
3. **Delivery & Seller Performance** — delivery delay by state, top sellers by revenue, payment type distribution

## Dashboard Screenshots

### Executive Overview
![Executive Overview](page1_executive_overview.png)

### Customer & Retention
![Customer & Retention](page2_customer_retention.png)

### Delivery & Seller Performance
![Delivery & Seller Performance](page3_delivery_seller_performance.png)

## Files in This Repo

- `olist_analysis_queries.sql` — all 6 business SQL queries with comments
- `README.md` — this file
- `screenshots/` — dashboard page exports

## Data Limitations

- ~1,473 orders had products without a mapped English category name and were excluded from category-level analysis.
- The dataset ends in September 2018, so the apparent revenue drop at the very end reflects the end of data collection, not an actual business decline.
