CREATE DATABASE Customers_transactions;
UPDATE customers SET Gender = NULL WHERE Gender = ''; 
UPDATE customers SET Age = NULL WHERE Age = '';  

ALTER TABLE customers MODIFY Age INT NULL; 

SELECT * FROM customers; 

CREATE TABLE Transactions 
(date_new DATE,
Id_check INT, 
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2)
); 

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_final.csv"
INTO TABLE Transactions 
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n' 
IGNORE 1 ROWS;  

SHOW VARIABLES LIKE 'secure_file_priv'; 

SELECT * FROM Transactions; 

SELECT 
    COUNT(*) AS total_tx,
    COUNT(c.ID_client) AS matched_clients
FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.ID_client; 


WITH monthly_activity AS (
    SELECT 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS ym
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY ID_client, ym
),
clients_12_months AS (
    SELECT ID_client
    FROM monthly_activity
    GROUP BY ID_client
    HAVING COUNT(DISTINCT ym) = 12
)
SELECT * FROM clients_12_months; 




WITH clients_12_months AS (
    SELECT ID_client
    FROM (
        SELECT 
            ID_client,
            DATE_FORMAT(date_new, '%Y-%m') AS ym
        FROM transactions
        WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
        GROUP BY ID_client, ym
    ) t
    GROUP BY ID_client
    HAVING COUNT(*) = 12
)
SELECT 
    t.ID_client,
    AVG(t.Sum_payment) AS avg_check_period,
    SUM(t.Sum_payment) / 12 AS avg_monthly_sum,
    COUNT(*) AS total_operations
FROM transactions t
JOIN clients_12_months c ON t.ID_client = c.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY t.ID_client; 


SELECT 
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    AVG(Sum_payment) AS avg_check,
    COUNT(*) / COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS avg_operations,
    COUNT(DISTINCT ID_client) AS active_clients
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month
ORDER BY month;
 
 
 
WITH total AS (
    SELECT 
        COUNT(*) AS total_ops,
        SUM(Sum_payment) AS total_sum
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
)
SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    COUNT(*) / MAX(total.total_ops) AS ops_share_year,
    SUM(t.Sum_payment) / MAX(total.total_sum) AS sum_share_year
FROM transactions t
CROSS JOIN total
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month
ORDER BY month;

SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    c.Gender,
    COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) * 100 AS gender_pct,
    SUM(t.Sum_payment) / SUM(SUM(t.Sum_payment)) OVER (PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) * 100 AS spend_pct
FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month, c.Gender
ORDER BY month; 


SELECT 
    CASE 
        WHEN Age IS NULL THEN 'NA'
        WHEN Age < 10 THEN '0-9'
        WHEN Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN Age BETWEEN 50 AND 59 THEN '50-59'
        ELSE '60+'
    END AS age_group,
    SUM(t.Sum_payment) AS total_sum,
    COUNT(*) AS operations_count
FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.ID_client 
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY age_group
ORDER BY age_group;



WITH base AS (
    SELECT 
        QUARTER(t.date_new) AS q,
        CASE 
            WHEN c.Age IS NULL THEN 'NA'
            WHEN c.Age < 10 THEN '0-9'
            WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
            ELSE '60+'
        END AS age_group,
        t.Sum_payment
    FROM transactions t
    LEFT JOIN customers c ON t.ID_client = c.ID_client
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
)
SELECT 
    q,
    age_group,
    AVG(Sum_payment) AS avg_payment,
    COUNT(*) AS ops_count,
    COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY q) * 100 AS ops_pct
FROM base
GROUP BY q, age_group
ORDER BY q, age_group;