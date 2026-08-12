WITH month_ends AS (
    SELECT MAX(snapshot_date) AS month_end_date
    FROM fact.PortfolioSnapshot
    GROUP BY YEAR(snapshot_date), MONTH(snapshot_date)
),
client_advisor_asof AS (
    SELECT ps.snapshot_date, ps.client_business_key, ps.total_market_value_usd, ca.advisor_id
    FROM fact.PortfolioSnapshot ps
    JOIN month_ends me ON me.month_end_date = ps.snapshot_date
    JOIN dim.ClientAdvisor ca ON ca.client_business_key = ps.client_business_key
                              AND ps.snapshot_date >= ca.effective_from
                              AND (ca.effective_to IS NULL OR ps.snapshot_date < ca.effective_to)
),
advisor_month_aum AS (
    SELECT snapshot_date, advisor_id, SUM(total_market_value_usd) AS total_aum_usd
    FROM client_advisor_asof GROUP BY snapshot_date, advisor_id
)
SELECT advisor_id, snapshot_date AS month_end, total_aum_usd,
       LAG(total_aum_usd) OVER (PARTITION BY advisor_id ORDER BY snapshot_date) AS prev_month_aum,
       (total_aum_usd - LAG(total_aum_usd) OVER (PARTITION BY advisor_id ORDER BY snapshot_date))
         / LAG(total_aum_usd) OVER (PARTITION BY advisor_id ORDER BY snapshot_date) * 100 AS mom_pct_change
FROM advisor_month_aum
ORDER BY advisor_id, snapshot_date;