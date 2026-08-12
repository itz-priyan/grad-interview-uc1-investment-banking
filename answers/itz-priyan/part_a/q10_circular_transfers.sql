WITH transfer_out AS (
    SELECT transaction_id, client_business_key AS from_client, instrument_business_key, trade_date, quantity
    FROM fact.[Transaction] WHERE transaction_type = 'TRANSFER_OUT'
),
transfer_in AS (
    SELECT transaction_id, client_business_key AS to_client, instrument_business_key, trade_date, quantity
    FROM fact.[Transaction] WHERE transaction_type = 'TRANSFER_IN'
),
leg AS (
    SELECT o.transaction_id AS out_txn, i.transaction_id AS in_txn,
           o.from_client, i.to_client, o.instrument_business_key,
           o.trade_date AS out_date, i.trade_date AS in_date, o.quantity
    FROM transfer_out o
    JOIN transfer_in i ON i.instrument_business_key = o.instrument_business_key
                       AND i.quantity = o.quantity
                       AND i.trade_date BETWEEN DATEADD(day,-7,o.trade_date) AND DATEADD(day,7,o.trade_date)
                       AND i.to_client <> o.from_client
)
SELECT l1.from_client AS client_a, l1.to_client AS client_b, l1.instrument_business_key, l1.quantity,
       l1.out_date AS a_to_b_date, l2.out_date AS b_to_a_date
FROM leg l1
JOIN leg l2 ON l2.from_client = l1.to_client AND l2.to_client = l1.from_client
           AND l2.instrument_business_key = l1.instrument_business_key
           AND l2.out_date > l1.out_date AND l2.out_date <= DATEADD(day,90,l1.out_date);