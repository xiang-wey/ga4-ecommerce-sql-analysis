-- Query 1: Overview metrics: Sessions, Purchase revenue, Ecommerce purchases, AOV, Purchase rate, View_product_rate, View→Cart%, Cart→Purchase%, Avg Basket Size, Revenue/User) 
WITH raw_data AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date) AS event_date,
    CONCAT(user_pseudo_id, '-',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key='ga_session_id') AS STRING)
      ) AS session_key,
    user_pseudo_id,
    event_name,
    ecommerce.purchase_revenue AS revenue,
    ecommerce.transaction_id AS transaction_id,
    (SELECT SUM(item.quantity) FROM UNNEST(items) AS item) AS item_qty

  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`

),
agg AS (
  SELECT
    event_date,
    COUNT(DISTINCT session_key) AS sessions,
    COUNT(DISTINCT CASE WHEN event_name='view_item' THEN session_key END) AS view_item_sessions,
    COUNT(DISTINCT CASE WHEN event_name='add_to_cart' THEN session_key END) AS cart_sessions,
    COUNT(DISTINCT CASE WHEN event_name='purchase' THEN session_key END) AS purchase_sessions,
    COUNT(DISTINCT CASE WHEN event_name='purchase' THEN transaction_id END) AS transactions,
    SUM(CASE WHEN event_name='purchase' THEN revenue END) AS revenue,
    SUM(CASE WHEN event_name='purchase' THEN item_qty END) AS basket_qty
  FROM raw_data GROUP BY 1
)
SELECT
  event_date, sessions,
  ROUND(SAFE_DIVIDE(view_item_sessions, sessions), 4) AS view_product_rate,
  ROUND(SAFE_DIVIDE(cart_sessions, view_item_sessions), 4) AS view_to_cart_rate,
  ROUND(SAFE_DIVIDE(purchase_sessions, cart_sessions), 4) AS cart_to_purchase_rate,
  ROUND(SAFE_DIVIDE(purchase_sessions, sessions), 4) AS purchase_rate,
  purchase_sessions AS ecommerce_purchases,
  revenue AS purchase_revenue,
  ROUND(SAFE_DIVIDE(revenue, transactions), 2) AS avg_purchase_revenue,
  ROUND(SAFE_DIVIDE(basket_qty, transactions), 2) AS avg_basket_size,
  ROUND(SAFE_DIVIDE(revenue, sessions), 2) AS revenue_per_user
FROM agg
ORDER BY event_date;

-- Query 2:What types of user actions (event_name) is the website tracking? List them all.
WITH 
raw_data as (
  SELECT
    PARSE_DATE('%Y%m%d', event_date)  AS event_date,
    event_name,
    COUNT(event_name) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS active_users
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY event_date, event_name
  ORDER BY event_date, event_count DESC
)

select 
  event_date
  ,event_name
  ,event_count
  ,SAFE_DIVIDE(event_count, SUM(event_count) OVER (PARTITION BY event_date))AS event_percent
  ,active_users
from raw_data
order by event_date,event_count desc
;

-- Query 3:Which traffic sources and mediums generate the most sessions, and what percentage of total sessions does each one represent?
WITH sess AS (
  SELECT
    traffic_source.source AS session_source,
    traffic_source.medium AS session_medium,
    CONCAT(user_pseudo_id, '-',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key='ga_session_id') AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name = 'session_start'
)

SELECT
  session_source, session_medium,
  COUNT(DISTINCT session_key) AS sessions,
  ROUND(COUNT(DISTINCT session_key) * 100.0 / SUM(COUNT(DISTINCT session_key)) OVER(), 2) AS pct_sessions
FROM sess
GROUP BY 1, 2
ORDER BY sessions DESC;

-- Query 4:For each traffic source/medium, how many sessions start, product-view events, checkouts, purchases, and first-time purchasers are there? 
SELECT
  traffic_source.source AS session_source,
  traffic_source.medium AS session_medium,
  COUNT(DISTINCT CASE WHEN event_name='session_start' THEN user_pseudo_id END) AS sessions,
  COUNTIF(event_name='view_item') AS item_view_events,
  COUNTIF(event_name='begin_checkout') AS checkouts,
  COUNTIF(event_name='purchase') AS ecommerce_purchases,
  COUNTIF(event_name='first_visit' AND EXISTS(
    SELECT 1 FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p
    WHERE p.user_pseudo_id = e.user_pseudo_id AND p.event_name='purchase')) AS first_time_purchasers
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` e

GROUP BY 1, 2
ORDER BY sessions DESC;

-- Query 5:How are active users distributed across device categories (mobile/desktop/tablet)?
SELECT 
  device.category AS device_category
  ,COUNT(DISTINCT user_pseudo_id) AS active_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY device_category
ORDER BY active_users DESC;

-- Query 6:Which countries have the highest number of active users?
SELECT 
  geo.country AS country
  ,COUNT(DISTINCT user_pseudo_id) AS active_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY country
ORDER BY active_users DESC
LIMIT 20;

-- Query 7:How are active users distributed across operating systems and browsers?
SELECT
  device.operating_system AS os,
  device.web_info.browser AS browser,
  COUNT(DISTINCT user_pseudo_id) AS active_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY 1, 2
ORDER BY active_users DESC;


-- Query 8:Which pages receive the most views, and how many active users visit each one?
SELECT
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key='page_location') AS page_path,
  COUNT(event_name) AS views,
  COUNT(DISTINCT user_pseudo_id) AS active_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE event_name = 'page_view'
GROUP BY page_path
ORDER BY views DESC
;


-- Query 9:For each product, how many views, add-to-cart actions, checkouts, units purchased, and how much revenue did it generate

-- filter các event_name mình cần lấy để tối ưu câu lệnh hơn
SELECT
  item.item_name,
  COUNTIF(event_name='view_item') AS views,
  COUNTIF(event_name='add_to_cart') AS added_to_cart,
  COUNTIF(event_name='begin_checkout') AS checked_out,
  SUM(CASE WHEN event_name='purchase' THEN item.quantity ELSE 0 END) AS items_purchased,
  SUM(CASE WHEN event_name='purchase' THEN item.price * item.quantity ELSE 0 END) AS item_revenue
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`,
UNNEST(items) AS item
WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')   -- lọc trước
GROUP BY item.item_name
ORDER BY views DESC
;


-- Query 10:For each device category, how many sessions complete each step of the checkout path — begin checkout, add shipping info, add payment info, purchase? 
WITH 
raw_data AS (
  SELECT
    device.category AS device_category,
    CONCAT(user_pseudo_id, '-',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key='ga_session_id') AS STRING)
    ) AS session_key,
    event_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('begin_checkout', 'add_shipping_info', 'add_payment_info', 'purchase')
)
,agg as (
  SELECT
    device_category,
    COUNT(DISTINCT CASE WHEN event_name='begin_checkout' THEN session_key END) AS session_begin_checkout,
    COUNT(DISTINCT CASE WHEN event_name='add_shipping_info' THEN session_key END) AS session_add_shipping,
    COUNT(DISTINCT CASE WHEN event_name='add_payment_info' THEN session_key END) AS session_add_payment,
    COUNT(DISTINCT CASE WHEN event_name='purchase' THEN session_key END) AS session_purchase
  FROM raw_data
  GROUP BY device_category
  ORDER BY session_begin_checkout DESC)

select 
    device_category,
    session_begin_checkout,
    session_add_shipping,
    session_add_payment,
    session_purchase,
    round(session_add_payment/session_begin_checkout ,2) as add_payment_rate,
    round(session_purchase/session_add_payment ,2) as purchase_rate
from agg
;
