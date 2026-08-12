SELECT client_business_key, COUNT(*) AS advisor_changes_2025
FROM dim.ClientAdvisor
WHERE effective_from >= '2025-01-01' AND effective_from < '2026-01-01'
  AND version > 1   -- version 1 is the initial assignment, not a "change"
GROUP BY client_business_key
HAVING COUNT(*) > 2;