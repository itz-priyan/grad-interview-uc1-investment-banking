WITH bounds AS
(
    SELECT
        MIN(snapshot_date) AS first_day,
        MAX(snapshot_date) AS last_day
    FROM fact.PortfolioSnapshot
    WHERE snapshot_date >= '2025-01-01'
      AND snapshot_date <  '2026-01-01'
),
client_advisor_asof AS
(
    SELECT
        ps.snapshot_date,
        ps.client_business_key,
        ps.total_market_value_usd,
        ca.advisor_id,
        b.first_day,
        b.last_day
    FROM fact.PortfolioSnapshot ps
    CROSS JOIN bounds b
    JOIN dim.ClientAdvisor ca
        ON ca.client_business_key = ps.client_business_key
       AND ps.snapshot_date >= ca.effective_from
       AND (
            ca.effective_to IS NULL
            OR ps.snapshot_date < ca.effective_to
       )
    WHERE ps.snapshot_date IN (b.first_day, b.last_day)
),
advisor_day_aum AS
(
    SELECT
        snapshot_date,
        advisor_id,
        first_day,
        last_day,
        SUM(total_market_value_usd) AS total_aum_usd
    FROM client_advisor_asof
    GROUP BY
        snapshot_date,
        advisor_id,
        first_day,
        last_day
),
pivoted AS
(
    SELECT
        advisor_id,
        MAX(
            CASE
                WHEN snapshot_date = first_day
                THEN total_aum_usd
            END
        ) AS aum_start,
        MAX(
            CASE
                WHEN snapshot_date = last_day
                THEN total_aum_usd
            END
        ) AS aum_end
    FROM advisor_day_aum
    GROUP BY advisor_id
)
SELECT
    p.advisor_id,
    a.first_name,
    a.last_name,
    p.aum_start,
    p.aum_end,

    p.aum_end - p.aum_start AS abs_growth_usd,

    CASE
        WHEN p.aum_start = 0 OR p.aum_start IS NULL
        THEN NULL
        ELSE
            ((p.aum_end - p.aum_start)
             / p.aum_start) * 100
    END AS pct_growth,

    RANK() OVER
    (
        ORDER BY
            CASE
                WHEN p.aum_start = 0 OR p.aum_start IS NULL
                THEN NULL
                ELSE
                    (p.aum_end - p.aum_start)
                    / p.aum_start
            END DESC
    ) AS growth_rank

FROM pivoted p
JOIN dim.Advisor a
    ON a.advisor_id = p.advisor_id
WHERE p.aum_start IS NOT NULL
  AND p.aum_end IS NOT NULL
ORDER BY growth_rank;