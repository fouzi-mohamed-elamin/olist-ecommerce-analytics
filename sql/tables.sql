create temporary table  temp_unique_reviews as
select * 
FROM (select 
      review_id,
      order_id,
      review_score,
      review_comment_title,
      review_comment_message,
      review_creation_date,
      review_answer_timestamp,
      ROW_NUMBER() OVER(partition by order_id ORDER BY review_creation_date desc,review_answer_timestamp,review_id desc)rn
      FROM order_reviews
      ) rank_reviews
      where rn=1;
      
create table orders_reviews as      
SELECT 
	o.*,
    r.review_id,
    r.review_score,
    r.review_comment_title,
    r.review_comment_message,
    r.review_creation_date,
    r.review_answer_timestamp
FROM orders o
LEFT JOIN temp_unique_reviews r 
    ON o.order_id = r.order_id;
    


CREATE TEMPORARY TABLE temp_aggregated_payments AS
SELECT 
    order_id,
    COUNT(payment_sequential) AS total_payment_sequences,
    SUM(payment_value) AS total_payment_value,
    MAX(payment_installments) AS max_payment_installments,
    GROUP_CONCAT(DISTINCT payment_type SEPARATOR ', ') AS payment_types
FROM order_payments
GROUP BY order_id;
 
CREATE TABLE orders_reviews_payments AS
SELECT 
    or_rev.*,
    p.total_payment_sequences,
    p.total_payment_value,
    p.max_payment_installments,
    p.payment_types
FROM orders_reviews or_rev
LEFT JOIN temp_aggregated_payments p 
    ON or_rev.order_id = p.order_id;
    
    
CREATE TABLE master_orders_with_customers AS
SELECT 
    mo.*,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    c.customer_city,
    c.customer_state
FROM  orders_reviews_payments mo
LEFT JOIN olist_customers c 
    ON mo.customer_id = c.customer_id; 
    
    
    

CREATE TABLE detailed_order_items_v2 AS
SELECT 
    
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.shipping_limit_date,
    oi.price,
    oi.freight_value,
    
 
    p.product_category_name,
    p.product_name_lenght,
    p.product_description_lenght,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,
    
  
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state

FROM order_items oi 
LEFT JOIN olist_products_dataset p 
    ON oi.product_id = p.product_id
LEFT JOIN olist_sellers_dataset s 
    ON oi.seller_id = s.seller_id;
    
    
    CREATE TABLE detailed_order_items_v3 AS
SELECT 
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.shipping_limit_date,
    oi.price,
    oi.freight_value,
    
    
    COALESCE(t.product_category_name_english, p.product_category_name) AS product_category_name,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,
    
    
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state

FROM order_items oi
LEFT JOIN olist_products_dataset p 
    ON oi.product_id = p.product_id
LEFT JOIN category_translation t 
    ON p.product_category_name = t.product_category_name
LEFT JOIN olist_sellers_dataset s 
    ON oi.seller_id = s.seller_id;
    
    
    SELECT 
    order_id, 
    product_id, 
    product_category_name, 
    price, 
    seller_city 
FROM detailed_order_items_v3 
LIMIT 10;



SELECT * FROM master_orders_with_customers;
