#1 список клиентов с непрерывной историей за год

WITH monthly_activity AS (
    SELECT
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS month_dt,
        COUNT(DISTINCT Id_check) AS operations_cnt,
        AVG(Sum_payment) AS avg_check,
        SUM(Sum_payment) AS month_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY ID_client, DATE_FORMAT(date_new, '%Y-%m')
),

continuous_clients AS (
    SELECT ID_client
    FROM monthly_activity
    GROUP BY ID_client
    HAVING COUNT(DISTINCT month_dt) = 12
),

total_sum AS (
    SELECT
        ID_client,
        SUM(Sum_payment) AS total_amount
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY ID_client
)

SELECT
    m.ID_client,
    m.month_dt,
    ROUND(m.avg_check,2) AS avg_check,
    ROUND(m.month_sum,2) AS avg_month_purchase,
    m.operations_cnt,
    ROUND(t.total_amount,2) AS total_amount_year
FROM monthly_activity m
JOIN continuous_clients c
    ON m.ID_client = c.ID_client
JOIN total_sum t
    ON m.ID_client = t.ID_client
ORDER BY m.ID_client, m.month_dt;

#2a средняя сумма чека в месяц;

SELECT
    DATE_FORMAT(date_new,'%Y-%m') AS month_dt,
    ROUND(AVG(Sum_payment),2) AS avg_check
FROM transactions
GROUP BY month_dt
ORDER BY month_dt;

#2b среднее количество операций в месяц;

SELECT
    DATE_FORMAT(date_new,'%Y-%m') AS month_dt,
    COUNT(*) AS operations_count
FROM transactions
GROUP BY month_dt
ORDER BY month_dt;

#2c среднее количество клиентов, которые совершали операции;

SELECT
    DATE_FORMAT(date_new,'%Y-%m') AS month_dt,
    COUNT(DISTINCT ID_client) AS clients_count
FROM transactions
GROUP BY month_dt
ORDER BY month_dt;

#2d долю от общего количества операций за год и долю в месяц от общей суммы операций;

WITH monthly_stats AS (
    SELECT
        DATE_FORMAT(date_new,'%Y-%m') AS month_dt,
        COUNT(*) AS operations_cnt,
        SUM(Sum_payment) AS amount_sum
    FROM transactions
    GROUP BY month_dt
),

total_stats AS (
    SELECT
        COUNT(*) AS total_operations,
        SUM(Sum_payment) AS total_amount
    FROM transactions
)

SELECT
    m.month_dt,
    m.operations_cnt,
    ROUND(
        m.operations_cnt * 100.0 /
        t.total_operations,2
    ) AS operations_share_pct,

    ROUND(
        m.amount_sum * 100.0 /
        t.total_amount,2
    ) AS amount_share_pct
FROM monthly_stats m
CROSS JOIN total_stats t
ORDER BY m.month_dt;

#2e вывести % соотношение M/F/NA в каждом месяце с их долей затрат;

SELECT
    DATE_FORMAT(t.date_new,'%Y-%m') AS month_dt,

    COALESCE(c.Gender,'NA') AS gender,

    COUNT(DISTINCT t.ID_client) AS clients_cnt,

    ROUND(
        COUNT(DISTINCT t.ID_client) * 100.0 /
        SUM(COUNT(DISTINCT t.ID_client))
        OVER(PARTITION BY DATE_FORMAT(t.date_new,'%Y-%m'))
    ,2) AS client_share_pct,

    ROUND(SUM(t.Sum_payment),2) AS total_spend,

    ROUND(
        SUM(t.Sum_payment) * 100.0 /
        SUM(SUM(t.Sum_payment))
        OVER(PARTITION BY DATE_FORMAT(t.date_new,'%Y-%m'))
    ,2) AS spend_share_pct

FROM transactions t
LEFT JOIN customers c
    ON t.ID_client = c.Id_client

GROUP BY
    DATE_FORMAT(t.date_new,'%Y-%m'),
    COALESCE(c.Gender,'NA')

ORDER BY month_dt, gender;

#3 возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации

SELECT
    CASE
        WHEN Age IS NULL THEN 'NO AGE'
        WHEN Age < 10 THEN '0-9'
        WHEN Age < 20 THEN '10-19'
        WHEN Age < 30 THEN '20-29'
        WHEN Age < 40 THEN '30-39'
        WHEN Age < 50 THEN '40-49'
        WHEN Age < 60 THEN '50-59'
        WHEN Age < 70 THEN '60-69'
        ELSE '70+'
    END AS age_group,

    COUNT(*) AS operations_cnt,

    ROUND(SUM(t.Sum_payment),2) AS total_amount,

    ROUND(
        SUM(t.Sum_payment) * 100.0 /
        SUM(SUM(t.Sum_payment)) OVER()
    ,2) AS amount_share_pct

FROM transactions t
LEFT JOIN customers c
    ON t.ID_client = c.Id_client

GROUP BY age_group
ORDER BY age_group;

#For quarter

SELECT
    CONCAT(
        YEAR(t.date_new),
        '-Q',
        QUARTER(t.date_new)
    ) AS quarter_dt,

    CASE
        WHEN Age IS NULL THEN 'NO AGE'
        WHEN Age < 10 THEN '0-9'
        WHEN Age < 20 THEN '10-19'
        WHEN Age < 30 THEN '20-29'
        WHEN Age < 40 THEN '30-39'
        WHEN Age < 50 THEN '40-49'
        WHEN Age < 60 THEN '50-59'
        WHEN Age < 70 THEN '60-69'
        ELSE '70+'
    END AS age_group,

    COUNT(*) AS operations_cnt,

    ROUND(AVG(Sum_payment),2) AS avg_check,

    ROUND(SUM(Sum_payment),2) AS total_amount

FROM transactions t
LEFT JOIN customers c
    ON t.ID_client = c.Id_client

GROUP BY
    quarter_dt,
    age_group

ORDER BY
    quarter_dt,
    age_group;