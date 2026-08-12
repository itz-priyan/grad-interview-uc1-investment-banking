SELECT t.client_business_key, c.client_code, t.instrument_business_key, i.ticker,
       SUM(t.quantity) AS total_quantity_acquired,
       SUM(t.quantity * t.price) / SUM(t.quantity) AS weighted_avg_purchase_price
FROM fact.[Transaction] t
JOIN dim.vw_CurrentClient c ON c.business_key = t.client_business_key
JOIN dim.vw_CurrentInstrument i ON i.business_key = t.instrument_business_key
WHERE t.transaction_type IN ('BUY', 'TRANSFER_IN')
GROUP BY t.client_business_key, c.client_code, t.instrument_business_key, i.ticker
ORDER BY t.client_business_key, t.instrument_business_key;