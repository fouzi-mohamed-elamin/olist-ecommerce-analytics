-- ==========================================
-- SECTION 1: Customer Service & Logistics
-- ==========================================

-- #1. What is the direct impact of shipping delays on customer review scores?
CREATE OR REPLACE VIEW v_shipping_delay_impact AS
SELECT 
    CASE 
        WHEN delay_vs_estimated_hours BETWEEN 1 AND 24 THEN '1. Minor Delay (1-24h)'
        WHEN delay_vs_estimated_hours BETWEEN 25 AND 72 THEN '2. Major Delay (25-72h)'
        WHEN delay_vs_estimated_hours > 72 THEN '3. Critical Delay (>72h)'
    END AS delay_tier,
    
    ROUND(SUM(CASE WHEN review_score BETWEEN 4 AND 5 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS '%_good_score',
    ROUND(SUM(CASE WHEN review_score = 3 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS '%_btw_score',
    ROUND(SUM(CASE WHEN review_score BETWEEN 0 AND 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS '%_bad_score',

    ROUND(AVG(seller_processing_hours / (seller_processing_hours + carrier_transit_hours) * 100), 2) AS '%avg_seller_share',
    ROUND(AVG(carrier_transit_hours / (seller_processing_hours + carrier_transit_hours) * 100), 2) AS '%avg_carrier_share'

FROM orders_master
WHERE delay_vs_estimated_hours > 0
GROUP BY delay_tier;


-- #2. What are the major geographical shipping bottlenecks affecting delivery time?
CREATE OR REPLACE VIEW v_customer_state_delays AS
SELECT 
    customer_state,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(CASE WHEN delay_vs_estimated_hours > 0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS delay_pct,
    ROUND(SUM(CASE WHEN delay_vs_estimated_hours <= 0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS on_time_pct
FROM orders_master
GROUP BY customer_state
ORDER BY delay_pct DESC;

CREATE OR REPLACE VIEW v_seller_state_count AS
SELECT 
    seller_state, 
    COUNT(DISTINCT seller_id) AS total_sellers
FROM detailed_order_items 
GROUP BY seller_state 
ORDER BY COUNT(DISTINCT seller_id) DESC;

CREATE OR REPLACE VIEW v_route_shipping_delays AS
SELECT 
    oi.seller_state,
    om.customer_state,
    COUNT(DISTINCT om.order_id) AS total_orders,
    ROUND(COUNT(DISTINCT CASE WHEN om.delay_vs_estimated_hours > 0 THEN om.order_id END) * 100.0 
        / COUNT(DISTINCT om.order_id), 2) AS pct_delay
FROM orders_master om
JOIN detailed_order_items oi ON om.order_id = oi.order_id
WHERE oi.seller_state IN ('SP','PR','MG','SC','RJ','RS')
GROUP BY oi.seller_state, om.customer_state
HAVING COUNT(DISTINCT om.order_id) >= 30
ORDER BY pct_delay DESC;


SELECT 
    oi.seller_state,
    om.customer_state,
    COUNT(DISTINCT om.order_id) AS total_orders,
    ROUND(COUNT(DISTINCT CASE WHEN om.delay_vs_estimated_hours > 0 THEN om.order_id END) * 100.0 
        / COUNT(DISTINCT om.order_id), 2) AS pct_delay
FROM orders_master om
JOIN detailed_order_items oi ON om.order_id = oi.order_id
WHERE oi.seller_state IN ('São Paulo','Paraná','Minas Gerais','Santa Catarina','Rio de Janeiro','Rio Grande do Sul')
GROUP BY oi.seller_state, om.customer_state
HAVING COUNT(DISTINCT om.order_id) >= 30
ORDER BY pct_delay DESC;

-- #3. What are the most frequent reasons in customer review comments and complaints?
CREATE OR REPLACE VIEW v_review_score_delay_comments AS
SELECT 
    review_score, 
    COUNT(review_comment_message) AS num_comments
FROM orders_master
WHERE delay_vs_estimated_hours > 0
GROUP BY review_score;

CREATE OR REPLACE VIEW v_review_complaints_summary AS
SELECT COUNT(review_comment_message) AS comment_count, 'delay' AS label
FROM orders_master
WHERE review_comment_message LIKE '%atraso%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'delay' AS label
FROM orders_master
WHERE review_comment_message LIKE '%atrasado%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'delay' AS label
FROM orders_master
WHERE review_comment_message LIKE '%demora%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'delay' AS label
FROM orders_master
WHERE review_comment_message LIKE '%demorou%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'not coming' AS label
FROM orders_master
WHERE review_comment_message LIKE '%não recebi%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'not coming' AS label
FROM orders_master
WHERE review_comment_message LIKE '%não chegou%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'not coming' AS label
FROM orders_master
WHERE review_comment_message LIKE '%não veio%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'not complete' AS label
FROM orders_master
WHERE review_comment_message LIKE '%faltando%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'not complete' AS label
FROM orders_master
WHERE review_comment_message LIKE '%incompleto%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'not complete' AS label
FROM orders_master
WHERE review_comment_message LIKE '%veio só%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'wreaked' AS label
FROM orders_master
WHERE review_comment_message LIKE '%quebrado%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'wreaked' AS label
FROM orders_master
WHERE review_comment_message LIKE '%defeito%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'wreaked' AS label
FROM orders_master
WHERE review_comment_message LIKE '%errado%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'wreaked' AS label
FROM orders_master
WHERE review_comment_message LIKE '%diferente%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'bad_qhality' AS label
FROM orders_master
WHERE review_comment_message LIKE '%ruim%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'bad_qhality' AS label
FROM orders_master
WHERE review_comment_message LIKE '%péssimo%'
UNION
SELECT COUNT(review_comment_message) AS comment_count, 'bad_qhality' AS label
FROM orders_master
WHERE review_comment_message LIKE '%horrível%';


-- ==========================================
-- SECTION 2: Customer Retention & Loyalty
-- ==========================================

-- #4. Why does the platform suffer from a low repeat purchase rate?
CREATE OR REPLACE VIEW v_repeat_purchase_rate AS
SELECT 
    SUM(num_orders) AS total_orders_count, 
    '%_once_purchase' AS state
FROM (
    SELECT customer_unique_id, COUNT(DISTINCT order_id) AS num_orders
    FROM orders_master
    GROUP BY customer_unique_id
    HAVING COUNT(DISTINCT order_id) = 1
) AS sub1
UNION
SELECT 
    SUM(num_orders) AS total_orders_count, 
    '%_many_purchase' AS state
FROM (
    SELECT customer_unique_id, COUNT(DISTINCT order_id) AS num_orders
    FROM orders_master
    GROUP BY customer_unique_id
    HAVING COUNT(DISTINCT order_id) > 1
) AS sub2;
CREATE OR REPLACE VIEW v_category_avg_review AS
SELECT 
    product_category_name, 
    ROUND(AVG(review_score), 2) AS avg_review_score, 
    COUNT(distinct tab1.order_id) AS total_orders
FROM detailed_order_items AS tab1
JOIN orders_master tab2 ON tab1.order_id = tab2.order_id
GROUP BY product_category_name
HAVING COUNT(distinct tab1.order_id) >= 30
ORDER BY avg_review_score DESC;

CREATE OR REPLACE VIEW v_category_complaints_breakdown AS
SELECT 
    oi.product_category_name,
    COUNT(DISTINCT CASE WHEN om.review_comment_message LIKE '%atraso%' 
             OR om.review_comment_message LIKE '%atrasado%'
             OR om.review_comment_message LIKE '%demora%'
             OR om.review_comment_message LIKE '%demorou%' 
        THEN om.order_id END) AS delay_count,

    COUNT(DISTINCT CASE WHEN om.review_comment_message LIKE '%não recebi%' 
             OR om.review_comment_message LIKE '%não chegou%'
             OR om.review_comment_message LIKE '%não veio%' 
        THEN om.order_id END) AS not_coming_count,

    COUNT(DISTINCT CASE WHEN om.review_comment_message LIKE '%faltando%' 
             OR om.review_comment_message LIKE '%incompleto%'
             OR om.review_comment_message LIKE '%veio só%' 
        THEN om.order_id END) AS not_complete_count,

    COUNT(DISTINCT CASE WHEN om.review_comment_message LIKE '%quebrado%' 
             OR om.review_comment_message LIKE '%defeito%'
             OR om.review_comment_message LIKE '%errado%'
             OR om.review_comment_message LIKE '%diferente%' 
        THEN om.order_id END) AS wreaked_count,

    COUNT(DISTINCT CASE WHEN om.review_comment_message LIKE '%ruim%' 
             OR om.review_comment_message LIKE '%péssimo%'
             OR om.review_comment_message LIKE '%horrível%' 
        THEN om.order_id END) AS bad_quality_count,

    COUNT(DISTINCT om.order_id) AS total_orders

FROM orders_master om
JOIN detailed_order_items oi ON om.order_id = oi.order_id
GROUP BY oi.product_category_name
HAVING COUNT(DISTINCT om.order_id) >= 30
ORDER BY delay_count DESC;


-- #5. What are the categories and products that achieve the highest loyalty and repeat purchase rate?
CREATE OR REPLACE VIEW v_category_loyalty_percentage AS
SELECT 
    product_category_name,
    state,
    ROUND(SUM(customer_count) * 100.0 / SUM(SUM(customer_count)) OVER(PARTITION BY product_category_name), 2) AS percentage
FROM (
    SELECT 
        tab2.product_category_name,
        CASE 
            WHEN COUNT(DISTINCT tab1.order_id) = 1 THEN 'Once_purchase'
            ELSE 'Many_purchase'
        END AS state,
        COUNT(DISTINCT tab1.customer_unique_id) AS customer_count
    FROM orders_master AS tab1
    JOIN detailed_order_items AS tab2 ON tab1.order_id = tab2.order_id
    GROUP BY tab2.product_category_name, tab1.customer_unique_id
) AS customer_states
GROUP BY product_category_name, state
ORDER BY product_category_name DESC;


-- #6. What is the average Customer Lifetime Value (CLV) and basket size by state?
CREATE OR REPLACE VIEW v_loyal_customers_spending AS
SELECT 
    customer_unique_id AS customer,
    COUNT(DISTINCT order_id) AS times_purchase,
    ROUND(SUM(total_payment_value), 2) AS total_payment_customer
FROM orders_master
group by customer_unique_id
HAVING count(distinct order_id) > 1
order by total_payment_customer desc;

CREATE OR REPLACE VIEW v_state_clv_summary AS
SELECT 
    customer_state,
    COUNT(*) AS num_loyal_customers,
    ROUND(AVG(clv_academic), 2) AS avg_clv,
    ROUND(SUM(clv_academic), 2) AS total_clv_state,
    ROUND(AVG(aov), 2) AS avg_aov,
    ROUND(AVG(total_orders), 2) AS avg_orders_per_customer
FROM (
    SELECT 
        customer_unique_id,
        customer_state,
        COUNT(DISTINCT order_id) AS total_orders,
        ROUND(SUM(total_payment_value) / COUNT(DISTINCT order_id), 2) AS aov,
        ROUND(DATEDIFF(MAX(order_purchase_timestamp), MIN(order_purchase_timestamp)) / 365.0, 2) AS lifespan_years,
        ROUND((SUM(total_payment_value) / COUNT(DISTINCT order_id)) 
            * (COUNT(DISTINCT order_id) / (DATEDIFF(MAX(order_purchase_timestamp), MIN(order_purchase_timestamp)) / 365.0))
            * (DATEDIFF(MAX(order_purchase_timestamp), MIN(order_purchase_timestamp)) / 365.0), 2) AS clv_academic
    FROM orders_master
    GROUP BY customer_unique_id, customer_state
    HAVING COUNT(DISTINCT order_id) > 1
) AS loyal_customers
GROUP BY customer_state
ORDER BY avg_clv DESC;


-- ==========================================
-- SECTION 3: Merchant Decision Support
-- ==========================================

-- #7. Who are the low-performing sellers, and what are the reasons for their underperformance?
CREATE OR REPLACE VIEW v_seller_performance_summary AS
SELECT 
    seller, 
    seller_state, 
    total_orders, 
    delayed_orders, 
    avg_rating,
    delay_complaints, 
    not_coming_complaints, 
    not_complete_complaints, 
    wreaked_complaints, 
    bad_quality_complaints,
    (delay_complaints + not_coming_complaints + not_complete_complaints 
     + wreaked_complaints + bad_quality_complaints) AS total_complaints,
    ROUND((delay_complaints + not_coming_complaints + not_complete_complaints 
     + wreaked_complaints + bad_quality_complaints) * 100.0 / total_orders, 2) AS total_complaint_pct
FROM (
    SELECT 
        seller_id AS seller,
        seller_state,
        COUNT(DISTINCT tab1.order_id) AS total_orders,
        COUNT(DISTINCT CASE WHEN delay_vs_estimated_hours > 0 THEN tab1.order_id END) AS delayed_orders,
        ROUND(AVG(review_score), 2) AS avg_rating,
        
        COUNT(DISTINCT CASE WHEN review_comment_message LIKE '%atraso%' 
            OR review_comment_message LIKE '%atrasado%'
            OR review_comment_message LIKE '%demora%'
            OR review_comment_message LIKE '%demorou%' 
            THEN tab1.order_id END) AS delay_complaints,
            
        COUNT(DISTINCT CASE WHEN review_comment_message LIKE '%não recebi%' 
            OR review_comment_message LIKE '%não chegou%'
            OR review_comment_message LIKE '%não veio%' 
            THEN tab1.order_id END) AS not_coming_complaints,
            
        COUNT(DISTINCT CASE WHEN review_comment_message LIKE '%faltando%' 
            OR review_comment_message LIKE '%incompleto%'
            OR review_comment_message LIKE '%veio só%' 
            THEN tab1.order_id END) AS not_complete_complaints,
            
        COUNT(DISTINCT CASE WHEN review_comment_message LIKE '%quebrado%' 
            OR review_comment_message LIKE '%defeito%'
            OR review_comment_message LIKE '%errado%'
            OR review_comment_message LIKE '%diferente%' 
            THEN tab1.order_id END) AS wreaked_complaints,
            
        COUNT(DISTINCT CASE WHEN review_comment_message LIKE '%ruim%' 
            OR review_comment_message LIKE '%péssimo%'
            OR review_comment_message LIKE '%horrível%' 
            THEN tab1.order_id END) AS bad_quality_complaints
            
    FROM detailed_order_items AS tab1
    JOIN orders_master AS tab2 ON tab1.order_id = tab2.order_id
    GROUP BY seller, seller_state
    HAVING COUNT(DISTINCT tab1.order_id) >= 30
) AS sub
ORDER BY total_complaint_pct DESC
LIMIT 20;


-- #8. What are the most in-demand product categories suffering from a shortage of sellers (Supply-Demand Gap)?
CREATE OR REPLACE VIEW v_supply_demand_gap AS
SELECT 
    product_category_name, 
    COUNT(DISTINCT order_id) AS num_orders,
    COUNT(DISTINCT seller_id) AS total_sellers,
    ROUND(COUNT(DISTINCT order_id) * 1.0 / COUNT(DISTINCT seller_id), 2) AS for_each_seller_num_orders
FROM detailed_order_items
GROUP BY product_category_name
ORDER BY for_each_seller_num_orders DESC;


-- #9. How does payment installment diversity affect purchase completion rate and order value?
CREATE OR REPLACE VIEW v_payment_installments_analysis AS
SELECT 
    max_payment_installments,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(total_payment_value), 2) AS total_revenue_by_installment,
    ROUND(AVG(total_payment_value), 2) AS avg_basket_size_aov
FROM orders_master
WHERE payment_types LIKE '%credit_card%'
GROUP BY max_payment_installments
ORDER BY max_payment_installments ASC;