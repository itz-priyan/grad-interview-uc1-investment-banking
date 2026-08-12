WITH buys AS (
    SELECT transaction_id, client_business_key, instrument_business_key, price,
           SUM(quantity) OVER (PARTITION BY client_business_key, instrument_business_key
                               ORDER BY trade_date, transaction_id) AS cum_after,
           SUM(quantity) OVER (PARTITION BY client_business_key, instrument_business_key
                               ORDER BY trade_date, transaction_id)
             - quantity AS cum_before
    FROM fact.[Transaction] WHERE transaction_type = 'BUY'
),
sells AS (
    SELECT transaction_id, client_business_key, instrument_business_key, trade_date, quantity, price,
           SUM(quantity) OVER (PARTITION BY client_business_key, instrument_business_key
                               ORDER BY trade_date, transaction_id) AS cum_after,
           SUM(quantity) OVER (PARTITION BY client_business_key, instrument_business_key
                               ORDER BY trade_date, transaction_id)
             - quantity AS cum_before
    FROM fact.[Transaction] WHERE transaction_type = 'SELL'
),
matched AS (
    SELECT s.transaction_id AS sell_transaction_id,
           (LEAST(b.cum_after, s.cum_after) - GREATEST(b.cum_before, s.cum_before)) AS matched_qty,
           b.price AS buy_price
    FROM sells s
    JOIN buys b ON b.client_business_key = s.client_business_key
               AND b.instrument_business_key = s.instrument_business_key
               AND b.cum_before < s.cum_after AND b.cum_after > s.cum_before
    WHERE (LEAST(b.cum_after, s.cum_after) - GREATEST(b.cum_before, s.cum_before)) > 0
),
agg AS (
    SELECT sell_transaction_id, SUM(matched_qty) AS quantity_matched, SUM(matched_qty * buy_price) AS cost_basis
    FROM matched GROUP BY sell_transaction_id
)
SELECT s.transaction_id AS sell_transaction_id, s.client_business_key, s.instrument_business_key,
       s.trade_date AS sell_date, s.quantity AS sell_quantity, s.price AS sell_price,
       COALESCE(a.quantity_matched, 0) AS quantity_matched,
       COALESCE(a.cost_basis, 0) AS cost_basis,
       s.quantity * s.price AS proceeds,
       s.quantity * s.price - COALESCE(a.cost_basis, 0) AS realized_pnl
FROM sells s
LEFT JOIN agg a ON a.sell_transaction_id = s.transaction_id
ORDER BY s.client_business_key, s.instrument_business_key, s.trade_date;