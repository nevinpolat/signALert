CREATE OR REPLACE TABLE `project_id.dataset.threat_intel_final` AS
WITH RankedData AS (
    -- Rank source A by risk_score
    SELECT 
        ip, risk_score, NULL AS abuse_score, 'A' AS source_data,
        ROW_NUMBER() OVER (ORDER BY risk_score DESC) as rank_in_source
    FROM `project_id.dataset.stg_cybersecurity_scored`

    
    UNION ALL
    
    -- Rank source B by abuse_score
    SELECT 
        ip_address, NULL AS risk_score, abuse_score, 'B' AS source_data,
        ROW_NUMBER() OVER (ORDER BY abuse_score DESC) as rank_in_source
    FROM `project_id.dataset.abuse_blacklist`

)
SELECT 
    ip, 
    risk_score, 
    abuse_score, 
    source_data,
    CASE
        WHEN source_data = 'A' THEN CAST(CEIL(rank_in_source / 910.0) AS INT64)
        WHEN source_data = 'B' THEN CAST(CEIL(rank_in_source / 90.0) AS INT64) 
    END AS scan_day
FROM RankedData
ORDER BY scan_day ASC, source_data ASC;