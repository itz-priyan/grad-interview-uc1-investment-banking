SELECT ps.client_business_key, c.client_code, ps.total_market_value_usd AS portfolio_value_usd
FROM fact.PortfolioSnapshot ps
JOIN dim.vw_CurrentClient c ON c.business_key = ps.client_business_key
WHERE ps.snapshot_date = '2025-12-31'
ORDER BY ps.client_business_key;