WITH ranked AS (
    SELECT instrument_business_key, price_date, [close],
           ROW_NUMBER() OVER (PARTITION BY instrument_business_key ORDER BY price_date DESC) AS rn
    FROM fact.InstrumentPrice
),
latest AS (SELECT * FROM ranked WHERE rn = 1),
start_px AS (SELECT * FROM ranked WHERE rn = 90)
SELECT TOP 10 l.instrument_business_key, i.ticker,
       s.[close] AS price_90d_ago, l.[close] AS latest_price,
       (l.[close] - s.[close]) / s.[close] * 100 AS pct_change
FROM latest l
JOIN start_px s ON s.instrument_business_key = l.instrument_business_key
JOIN dim.vw_CurrentInstrument i ON i.business_key = l.instrument_business_key
ORDER BY pct_change DESC;