# GA4 eCommerce Behavior & Funnel Analysis (Google BigQuery)

## Project Overview
An exploratory and funnel analysis on the **Google Analytics 4 (GA4) Obfuscated Sample eCommerce** dataset (`bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`) using **Google BigQuery SQL**. The project answers core business questions across traffic acquisition, user engagement, product performance, demographics, and checkout conversion.

## Tech Stack & Key SQL Techniques
* **Database / Engine:** Google BigQuery
* **Data Structure:** Event-based GA4 data with nested `STRUCT` (`device`, `geo`, `traffic_source`, `ecommerce`) and repeated `ARRAY` (`event_params`, `items`) fields
* **SQL Techniques:** Common Table Expressions (`CTEs`), `UNNEST()`, scalar subqueries, `CASE WHEN`, conditional aggregations (`COUNTIF`), window functions (`SUM() OVER`), composite session keys (`user_pseudo_id` + `ga_session_id`), and `SAFE_DIVIDE()`

## Key Business Questions Addressed
1. **Daily Overview & Funnel Metrics:** Tracked sessions, `view_product_rate`, `view_to_cart_rate`, `cart_to_purchase_rate`, `purchase_rate`, purchase sessions/revenue, Average Order Value (AOV), average basket size, and revenue per session.
2. **Event Tracking & Share:** Listed tracked `event_name` actions, event volume, daily share of total events, and active users.
3. **Traffic Source & Medium:** Identified top session sources/mediums, percentage share of sessions, item views, checkouts, purchases, and first-time purchasers.
4. **Demographics & Tech Environment:** Analyzed active users across device categories (`mobile`, `desktop`, `tablet`), top 20 countries, operating systems, and browsers.
5. **Pages & Product Funnel:** Evaluated top `page_location` views/active users and item-level `view_item`, `add_to_cart`, `begin_checkout`, units sold, and revenue.
6. **Checkout Funnel by Device:** Measured progression from `begin_checkout` → `add_shipping_info` → `add_payment_info` → `purchase` across device categories.

## Repository Structure
* `sql/` — Modular BigQuery SQL scripts organized by analytical theme.
* `images/` — Screenshots of query outputs or supporting charts.

## Notes & Methodology
* **Session Key:** Combined `user_pseudo_id` and `ga_session_id` to avoid session collisions across distinct users.
* **Ecommerce Fields:** Filtered or conditioned on `purchase` events when aggregating `ecommerce` transaction metrics and item purchase quantities/revenue.
