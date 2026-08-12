SELECT h.client_business_key, c.client_code, h.instrument_business_key, i.ticker, i.status, h.quantity
FROM fact.Holding h
JOIN dim.vw_CurrentInstrument i ON i.business_key = h.instrument_business_key
JOIN dim.vw_CurrentClient c ON c.business_key = h.client_business_key
WHERE h.as_of_date = (SELECT MAX(as_of_date) FROM fact.Holding)
  AND i.status = 'DELISTED'
  AND h.quantity <> 0
ORDER BY h.client_business_key, i.ticker;