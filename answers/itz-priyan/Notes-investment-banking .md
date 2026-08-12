# Investment Banking SQL Assessment — Assumptions Log & Methodology

## Part A: Query Questions Assumptions Log

* **Q1 (Client portfolio value as of 31-Dec-2025):** Assumes latest holding snapshot on or before 2025-12-31 joined with the latest available instrument price and USD FX rate on or before that date.

* **Q2 (Advisor changes in 2025):** Assumes advisor transitions are measured by counting version records in `dim.ClientAdvisor` created within calendar year 2025 (`effective_from` in 2025).

* **Q3 (Sector change while held):** Assumes an open position spans from the first trade date to the last trade/holding date, intersecting with SCD2 effective date ranges of `dim.Instrument`.

* **Q4 (KYC expired transactions):** Assumes KYC expires when `trade_date >= effective_to` of the client version with no active successor version existing at trade time.

* **Q5 (Delisted holdings):** Assumes active positions are derived from `rpt.vw_LatestHolding` where `quantity > 0` and current instrument status in `dim.vw_CurrentInstrument` equals `'DELISTED'`.

* **Q6 (Realized P&L FIFO):** Assumes standard sequential FIFO lot consumption matching `SELL` trades against prior `BUY` and `TRANSFER_IN` lots for the same client and instrument.

* **Q7 (Top 10 gainers over 90 trading days):** Assumes percentage gain is calculated comparing the latest available dataset price against the close price 90 trading days prior.

* **Q8 (Stale prices):** Assumes stale instruments are those missing price records in `fact.InstrumentPrice` over the trailing 5 trading days relative to the maximum price date in the database.

* **Q9 (Negative holdings):** Assumes data integrity exceptions are identified where holding quantity is negative (`quantity < 0`) or `is_negative_flag = 1`.

* **Q10 (Circular transfers):** Assumes circular transfer chains consist of `TRANSFER_OUT` from Client A to B followed by `TRANSFER_OUT` from B to A for the same instrument and quantity within 30 days.

* **Q11 (Advisor AUM trend MoM):** Assumes month-end portfolio market values from `fact.PortfolioSnapshot` are aggregated per advisor based on active `dim.ClientAdvisor` relationships at snapshot dates.

* **Q12 (Pre-spike purchases):** Assumes a price spike occurs when `close_price` rises by $\ge 15\%$ within 7 calendar days following the purchase date.

* **Q13 (Weighted average purchase price):** Assumes total acquisition cost divided by total acquired quantity across all historical `BUY` and `TRANSFER_IN` transactions.

* **Q14 (Advisor growth ranking):** Assumes annual growth is measured as percentage change in total client portfolio value between the first and last snapshot date of the year.

* **Q15 (Advisor switch followed by decline):** Assumes portfolio decline is identified where market value drops $>20\%$ within 90 days following a client advisor switch date.

---

## Part B: Business Case Assumptions & Detailed Explanation

* **B1 (b1_advisor_commissions_aug2025.sql):** All transaction commissions in August 2025 are assigned to relationship advisors using point-in-time date matching (`trade_date BETWEEN effective_from AND ISNULL(effective_to, '9999-12-31')`).


* **B2 (b2_portfolio_value_31aug2025.sql):** Client holdings on or before `2025-08-31` are valued using the latest market closing price and FX exchange rate on or before `2025-08-31`, with all final assets converted to USD.


* **B3 (b3_valuation_methodology_notes.md):** Implements carry-forward logic using `CROSS APPLY` and `OUTER APPLY` to ensure non-trading days or missing price dates do not result in null portfolio valuations.


* **B4 (b4_usd_reporting_check.sql):** Validates that all non-USD instruments and cash balances are accurately multiplied by the corresponding exchange rate to produce a uniform USD balance sheet.

### Explanation: Handling Mid-Month Advisor Changes (Client C001)

When evaluating transactional metrics such as commissions during a month where a client transfers advisors (such as client **C001** during August 2025), point-in-time attribution is critical. Joined via SCD2 date boundaries—`trade_date >= effective_from AND (trade_date < effective_to OR effective_to IS NULL)`—the queries attribute transactions strictly to the advisor who managed the client on the exact date the trade was executed. For C001, trades occurring before the mid-month transfer date are assigned to the outgoing advisor, while trades executed on or after that date are assigned to the incoming advisor. 

If a naive `is_current = 1` join were used instead, the database would evaluate only the current active advisor record at query execution time. This would incorrectly retroactively attribute all of C001’s early-August transactions and earned commissions to the incoming advisor. Consequently, historical performance reporting would be corrupted, outgoing advisors would be deprived of earned commission credits, and audit compliance for point-in-time trade responsibility would fail.