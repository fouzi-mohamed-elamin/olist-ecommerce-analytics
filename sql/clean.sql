SELECT * FROM `olis.db`.orders_master;
WITH NormalizedCities AS (
    SELECT 
        geolocation_city AS original_name,
        LOWER(TRIM(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
            REPLACE(REPLACE(
                geolocation_city, 'á', 'a'), 'à', 'a'), 'â', 'a'), 'ã', 'a'), 'ä', 'a'),
                'é', 'e'), 'ê', 'e'), 'í', 'i'), 
                'ó', 'o'), 'ô', 'o'), 'õ', 'o'), 'ö', 'o'),
                'ú', 'u'), 'ü', 'u'), 
                'ç', 'c'), 'º', 'o'), '.', '')
        )) AS clean_name
    FROM geolocation
)
SELECT 
    MIN(original_name) AS representative_city,
    COUNT(*) AS total_occurrences,
    GROUP_CONCAT(DISTINCT original_name) AS all_variants_found
FROM NormalizedCities
GROUP BY clean_name
HAVING COUNT(*) > 1
ORDER BY total_occurrences DESC;
SET SQL_SAFE_UPDATES = 0;

UPDATE detailed_order_items
SET seller_state = TRIM(REPLACE(REPLACE(seller_state, '\r', ''), '\n', ''));

UPDATE orders_master
SET customer_state = TRIM(REPLACE(REPLACE(customer_state, '\r', ''), '\n', ''));







SET SQL_SAFE_UPDATES = 0;
UPDATE detailed_order_items
SET seller_state = TRIM(REPLACE(REPLACE(seller_state, '\r', ''), '\n', ''));


SET SQL_SAFE_UPDATES = 0;
alter table detailed_order_items
modify column seller_state varchar(50);
UPDATE detailed_order_items
SET seller_state = CASE seller_state
    WHEN 'AC' THEN 'Acre'
    WHEN 'AL' THEN 'Alagoas'
    WHEN 'AP' THEN 'Amapá'
    WHEN 'AM' THEN 'Amazonas'
    WHEN 'BA' THEN 'Bahia'
    WHEN 'CE' THEN 'Ceará'
    WHEN 'DF' THEN 'Distrito Federal'
    WHEN 'ES' THEN 'Espírito Santo'
    WHEN 'GO' THEN 'Goiás'
    WHEN 'MA' THEN 'Maranhão'
    WHEN 'MT' THEN 'Mato Grosso'
    WHEN 'MS' THEN 'Mato Grosso do Sul'
    WHEN 'MG' THEN 'Minas Gerais'
    WHEN 'PA' THEN 'Pará'
    WHEN 'PB' THEN 'Paraíba'
    WHEN 'PR' THEN 'Paraná'
    WHEN 'PE' THEN 'Pernambuco'
    WHEN 'PI' THEN 'Piauí'
    WHEN 'RJ' THEN 'Rio de Janeiro'
    WHEN 'RN' THEN 'Rio Grande do Norte'
    WHEN 'RS' THEN 'Rio Grande do Sul'
    WHEN 'RO' THEN 'Rondônia'
    WHEN 'RR' THEN 'Roraima'
    WHEN 'SC' THEN 'Santa Catarina'
    WHEN 'SP' THEN 'São Paulo'
    WHEN 'SE' THEN 'Sergipe'
    WHEN 'TO' THEN 'Tocantins'
    ELSE seller_state
END;




