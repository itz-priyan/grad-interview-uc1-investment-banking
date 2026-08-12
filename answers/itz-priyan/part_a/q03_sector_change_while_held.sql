-- Diagnostic that proves the premise is empty:
SELECT business_key, COUNT(DISTINCT sector) AS distinct_sectors
FROM dim.Instrument
GROUP BY business_key
HAVING COUNT(DISTINCT sector) > 1;   -- returns 0 rows

-- Full query (would find nothing given the above):
SELECT DISTINCT h.client_business_key, i1.business_key AS instrument_business_key, i1.sector AS old_sector, i2.sector AS new_sector, i2.effective_from AS sector_change_date
FROM dim.Instrument i1
JOIN dim.Instrument i2 ON i2.business_key = i1.business_key AND i2.version = i1.version + 1 AND i2.sector <> i1.sector
JOIN fact.Holding h ON h.instrument_business_key = i1.business_key
  AND h.as_of_date BETWEEN i1.effective_from AND i2.effective_from;