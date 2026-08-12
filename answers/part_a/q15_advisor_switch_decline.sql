WITH switches AS (
    SELECT client_business_key, effective_from AS switch_date, advisor_id AS new_advisor_id
    FROM dim.ClientAdvisor WHERE version > 1
),
switch_value AS (
    SELECT s.*, ps.total_market_value_usd AS aum_at_switch
    FROM switches s
    JOIN fact.PortfolioSnapshot ps ON ps.client_business_key = s.client_business_key
        AND ps.snapshot_date = (SELECT MAX(ps2.snapshot_date) FROM fact.PortfolioSnapshot ps2
                                 WHERE ps2.client_business_key = s.client_business_key AND ps2.snapshot_date <= s.switch_date)
),
future_min AS (
    SELECT sv.client_business_key, sv.switch_date, sv.new_advisor_id, sv.aum_at_switch,
           MIN(ps.total_market_value_usd) AS min_aum_next_90d
    FROM switch_value sv
    JOIN fact.PortfolioSnapshot ps ON ps.client_business_key = sv.client_business_key
        AND ps.snapshot_date > sv.switch_date AND ps.snapshot_date <= DATEADD(day,90,sv.switch_date)
    GROUP BY sv.client_business_key, sv.switch_date, sv.new_advisor_id, sv.aum_at_switch
)
SELECT fm.*, c.client_code, (min_aum_next_90d - aum_at_switch) / aum_at_switch * 100 AS pct_decline
FROM future_min fm
JOIN dim.vw_CurrentClient c ON c.business_key = fm.client_business_key
WHERE aum_at_switch > 0
  AND (min_aum_next_90d - aum_at_switch) / aum_at_switch <= -0.20
ORDER BY pct_decline;