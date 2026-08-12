WITH recent_days AS (
    SELECT DISTINCT TOP 5 price_date FROM fact.InstrumentPrice ORDER BY price_date DESC
),
threshold AS (SELECT MIN(price_date) AS cutoff_date FROM recent_days),
latest_per_instr AS (
    SELECT instrument_business_key, MAX(price_date) AS last_price_date
    FROM fact.InstrumentPrice GROUP BY instrument_business_key
)
SELECT lpi.instrument_business_key, i.ticker, i.status, lpi.last_price_date
FROM latest_per_instr lpi
CROSS JOIN threshold t
JOIN dim.vw_CurrentInstrument i ON i.business_key = lpi.instrument_business_key
WHERE lpi.last_price_date < t.cutoff_date
ORDER BY lpi.last_price_date;