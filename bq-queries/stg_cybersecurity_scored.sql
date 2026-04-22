CREATE OR REPLACE TABLE `project_id.dataset.stg_cybersecurity_scored`
CLUSTER BY attack_type, ip
AS
WITH WeightedComponents AS (
  SELECT
    src_ip AS ip,
    url,
    dst_port,
    attack_type,
    bytes_sent,
    bytes_received,
    is_internal_traffic,
    label,
    -- 1. URL Threat Component (Max 20)
    CASE
      WHEN REGEXP_CONTAINS(LOWER(url), r'phpmyadmin|config') THEN 20
      WHEN REGEXP_CONTAINS(LOWER(url), r'admin|login') THEN 10
      ELSE 0
    END AS url_score,
    -- 2. Port Risk Component (Max 15)
    CASE
      WHEN dst_port IN (22, 3389, 445) THEN 15
      WHEN dst_port IN (80, 443) THEN 2
      ELSE 5
    END AS port_score,
    -- 3. Attack Type Component (Max 45) - The most heavy weight
    CASE
      WHEN attack_type = 'c2' THEN 45
      WHEN attack_type = 'exploit-attempt' THEN 40
      WHEN attack_type = 'command-injection' THEN 35
      WHEN attack_type = 'sql-injection' THEN 30
      WHEN attack_type = 'xss' THEN 25
      WHEN attack_type = 'ddos' THEN 25
      WHEN attack_type = 'brute-force' THEN 20
      WHEN attack_type = 'port-scan' THEN 15
      ELSE 0
    END AS attack_score,
    -- 4. Traffic Volume / Anomaly (Max 10)
    CASE
      WHEN (bytes_sent + bytes_received) > 100000 THEN 10
      WHEN (bytes_sent + bytes_received) > 50000 THEN 5
      ELSE 0
    END AS volume_score,
    -- 5. Confidence/Label Modifier (Max 10)
    CASE WHEN CAST(label AS INT64) = 1 THEN 10 ELSE 0 END AS confidence_score
  FROM `project_id.dataset.cybersecurity`
)
SELECT
  *,
  -- Summing the components (Max total = 100)
  -- If internal, we apply a 0.8x multiplier rather than a flat subtraction
  -- to maintain the relative importance of the threats found.
  GREATEST(0, LEAST(100, 
    (url_score + port_score + attack_score + volume_score + confidence_score) * (CASE WHEN is_internal_traffic THEN 0.8 ELSE 1.0 END)
  )) AS risk_score
FROM WeightedComponents;