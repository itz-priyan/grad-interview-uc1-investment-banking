WITH buys AS (
    SELECT t.transaction_id, t.client_business_key, t.instrument_business_key, t.trade_date, t.quantity, t.price
    FROM fact.[Transaction] t WHERE t.transaction_type = 'BUY'
),
buy_base_price AS (
    SELECT b.*, p.[close] AS market_close_on_buy_date
    FROM buys b
    JOIN fact.InstrumentPrice p ON p.instrument_business_key = b.instrument_business_key AND p.price_date = b.trade_date
),
future_spike AS (
    SELECT bp.transaction_id,
           MIN(CASE WHEN (fp.[close]-bp.market_close_on_buy_date)/bp.market_close_on_buy_date >= 0.15 THEN fp.price_date END) AS spike_date,
           MAX((fp.[close]-bp.market_close_on_buy_date)/bp.market_close_on_buy_date*100) AS max_pct_gain_next_7d
    FROM buy_base_price bp
    JOIN fact.InstrumentPrice fp ON fp.instrument_business_key = bp.instrument_business_key
                                 AND fp.price_date > bp.trade_date AND fp.price_date <= DATEADD(day,7,bp.trade_date)
    GROUP BY bp.transaction_id
)
SELECT bp.transaction_id, bp.client_business_key, c.client_code, bp.instrument_business_key, i.ticker,
       bp.trade_date AS buy_date, bp.quantity, bp.price AS buy_price,
       fs.spike_date, fs.max_pct_gain_next_7d
FROM buy_base_price bp
JOIN future_spike fs ON fs.transaction_id = bp.transaction_id AND fs.spike_date IS NOT NULL
JOIN dim.vw_CurrentClient c ON c.business_key = bp.client_business_key
JOIN dim.vw_CurrentInstrument i ON i.business_key = bp.instrument_business_key
ORDER BY bp.client_business_key, bp.trade_date;