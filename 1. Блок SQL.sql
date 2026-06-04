CREATE DATABASE Customers_transactions;

UPDATE customers SET Gender = NULL WHERE Gender = '';
UPDATE customers SET Age = NULL WHERE Age = '';
ALTER TABLE Customers MODIFY Age INT NULL;

SELECT * FROM Customers;
SELECT * FROM Transactions;

CREATE TABLE Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL (10,3),
Sum_payment DECIMAL (10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';

# 1 пункт задачи:

WITH reg_clients AS (
    SELECT ID_client FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY ID_client
    HAVING COUNT(DISTINCT EXTRACT(YEAR_MONTH FROM date_new)) = 12),
client_base AS (
    SELECT t.ID_client, COUNT(t.Id_check) as total_operations, SUM(t.Sum_payment) as total_sum,
        SUM(t.Sum_payment) / COUNT(DISTINCT t.Id_check) as avg_check
    FROM transactions t
    JOIN reg_clients rc ON t.ID_client = rc.ID_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
    GROUP BY t.ID_client
)
SELECT ID_client, avg_check, (total_sum / 12) as avg_month_payment, total_operations
FROM client_base;

# 2 пункт задачи:

WITH monthly_s AS (
    SELECT DATE_FORMAT(t.date_new, '%Y-%m') as transaction_month,
        COUNT(t.Id_check) as month_operations,           
        COUNT(DISTINCT t.Id_check) as month_checks, 
        SUM(t.Sum_payment) as month_payment_sum,          
        COUNT(DISTINCT t.ID_client) as month_active_clients, 
        SUM(CASE WHEN c.Gender = 'M' THEN t.Sum_payment ELSE 0 END) as sum_m,
        SUM(CASE WHEN c.Gender = 'F' THEN t.Sum_payment ELSE 0 END) as sum_f,
        SUM(CASE WHEN c.Gender IS NULL OR c.Gender NOT IN ('M', 'F') THEN t.Sum_payment ELSE 0 END) as sum_na,
        COUNT(DISTINCT CASE WHEN c.Gender = 'M' THEN t.ID_client END) as count_m,
        COUNT(DISTINCT CASE WHEN c.Gender = 'F' THEN t.ID_client END) as count_f,
        COUNT(DISTINCT CASE WHEN c.Gender IS NULL OR c.Gender NOT IN ('M', 'F') THEN t.ID_client END) as count_na
    FROM transactions t
    LEFT JOIN customers c ON t.ID_client = c.ID_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
)
SELECT transaction_month, (month_payment_sum / month_checks) as avg_check_amount,
    month_operations as total_operations_month, month_active_clients,
    (month_operations / SUM(month_operations) OVER()) * 100 as pct_year_operations,
    (month_payment_sum / SUM(month_payment_sum) OVER()) * 100 as pct_year_payments,
    (count_m / month_active_clients) * 100 as client_pct_male,
    (count_f / month_active_clients) * 100 as client_pct_female,
    (count_na / month_active_clients) * 100 as client_pct_na,
    (sum_m / month_payment_sum) * 100 as spend_pct_male,
    (sum_f / month_payment_sum) * 100 as spend_pct_female,
    (sum_na / month_payment_sum) * 100 as spend_pct_na
FROM monthly_s
ORDER BY transaction_month;

# 3 пункт задачи:

WITH client_age_groups AS (
    SELECT t.Id_check, t.Sum_payment, CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) as quarter_period,
        CASE 
            WHEN c.Age IS NULL OR c.Age = 0 THEN 'No Data'
            WHEN c.Age < 20 THEN 'Under 20'
            WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
            ELSE '70+' 
        END as age_group
    FROM transactions t
    LEFT JOIN customers c ON t.ID_client = c.Id_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
),
aggregats AS (
    SELECT age_group, quarter_period, COUNT(Id_check) as count_operations, SUM(Sum_payment) as total_sum
    FROM client_age_groups
    GROUP BY age_group, quarter_period
)
SELECT age_group, quarter_period, count_operations as quart_oper,
    total_sum as quarter_sum,
    (total_sum / count_operations) as avg_check_in_group_quarter,
    (count_operations / SUM(count_operations) OVER(PARTITION BY quarter_period)) * 100 as pct_operations_of_quarter,
    (total_sum / SUM(total_sum) OVER(PARTITION BY quarter_period)) * 100 as pct_sum_of_quarter,
    (total_sum / SUM(total_sum) OVER()) * 100 as pct_sum_of_total_year
FROM aggregats
ORDER BY age_group, quarter_period;