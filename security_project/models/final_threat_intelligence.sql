{{ config(
    materialized='table',
    partition_by={"field": "timestamp", "data_type": "TIMESTAMP"},
    cluster_by=["severity_level", "attack_type"]
) }}

WITH geopolitical_risk AS (
    SELECT 'RU' AS country_code, 2.0 AS geo_multiplier UNION ALL
    SELECT 'CN', 2.0 UNION ALL
    SELECT 'KP', 2.5 UNION ALL
    SELECT 'IR', 2.2 UNION ALL
    SELECT 'US', 1.0 UNION ALL
    SELECT 'IN', 1.0
),

asset_criticality AS (
    SELECT 1433 AS port, 'Database' AS asset_type, 2.0 AS importance_factor UNION ALL
    SELECT 5432, 'Database', 2.0 UNION ALL
    SELECT 22, 'Management', 1.8 UNION ALL
    SELECT 3389, 'Management', 1.8 UNION ALL
    SELECT 443, 'Web', 1.1 UNION ALL
    SELECT 80, 'Web', 1.0
),

enriched_scoring AS (
    SELECT
        e.src_ip AS ip,
        e.timestamp,
        e.attack_type,
        e.dst_port,
        e.is_internal_traffic,
        e.url,
        bi.country,
        (
            CASE 
                WHEN e.attack_type = 'benign' THEN 0 
                -- Enhanced Payload Regex
                WHEN REGEXP_CONTAINS(LOWER(e.url), r'phpmyadmin|config|\.env|backup|/etc/passwd|cmd\.exe|powershell') THEN 50
                WHEN REGEXP_CONTAINS(LOWER(e.url), r'<script|alert\(|onerror|%3cscript') THEN 40 -- XSS Detection
                WHEN REGEXP_CONTAINS(LOWER(e.url), r'admin|login|wp-admin|shell|auth') THEN 20
                ELSE 0 
            END +
            CASE 
                WHEN e.attack_type = 'c2' THEN 80 
                WHEN e.attack_type = 'exploit-attempt' THEN 70 
                WHEN e.attack_type = 'command-injection' THEN 60
                WHEN e.attack_type = 'sql-injection' THEN 50
                WHEN e.attack_type = 'ddos' THEN 40
                WHEN e.attack_type IN ('credential-stuffing', 'brute-force') THEN 35
                WHEN e.attack_type = 'xss' THEN 25
                WHEN e.attack_type = 'port-scan' THEN 10
                ELSE 0 
            END +
            (COALESCE(bl.abuse_score, 0) * 0.4)
        ) AS base_behavior_score
    FROM {{ source('cyber_security', 'cybersecurity') }} e
    LEFT JOIN {{ source('cyber_security', 'enriched_threat_intel') }} bi ON e.src_ip = bi.ip
    LEFT JOIN {{ source('cyber_security', 'abuse_blacklist') }} bl ON e.src_ip = bl.ip_address
),

risk_context AS (
    SELECT 
        s.*,
        CASE 
            WHEN s.attack_type = 'sql-injection' AND s.dst_port IN (1433, 5432) THEN 2.2 -- Boosted Database risk
            WHEN s.attack_type IN ('credential-stuffing', 'brute-force') AND s.dst_port IN (22, 3389) THEN 1.8
            WHEN s.attack_type = 'command-injection' AND s.dst_port IN (80, 443) THEN 1.5
            ELSE 1.0
        END AS relevance_multiplier,
        COALESCE(gr.geo_multiplier, 1.0) as geo_mult,
        COALESCE(ac.importance_factor, 1.0) as asset_mult
    FROM enriched_scoring s
    LEFT JOIN geopolitical_risk gr ON s.country = gr.country_code
    LEFT JOIN asset_criticality ac ON s.dst_port = ac.port
),

final_calculations AS (
    SELECT 
        *,
        GREATEST(
            CASE WHEN is_internal_traffic AND attack_type != 'benign' THEN 60 ELSE 0 END,
            LEAST(100, (base_behavior_score * geo_mult * asset_mult * relevance_multiplier))
        ) AS final_risk_score,
        CASE
            WHEN attack_type = 'port-scan' THEN 'T1046: Network Service Discovery'
            WHEN attack_type IN ('credential-stuffing', 'brute-force') THEN 'T1110: Brute Force'
            WHEN attack_type = 'sql-injection' THEN 'T1190: Exploit Public-Facing Application'
            WHEN attack_type = 'c2' THEN 'T1071: Application Layer Protocol'
            WHEN attack_type = 'ddos' THEN 'T1498: Network Denial of Service'
            WHEN attack_type = 'command-injection' THEN 'T1059: Command and Scripting Interpreter'
            WHEN attack_type = 'xss' THEN 'T1189: Drive-by Compromise'
            WHEN attack_type = 'exploit-attempt' THEN 'T1210: Exploitation of Remote Services'
            ELSE 'T1595: Active Scanning'
        END AS mitre_technique
    FROM risk_context
)

SELECT 
    *,
    CASE 
        WHEN final_risk_score >= 85 OR (is_internal_traffic AND final_risk_score > 70) THEN 'RED'
        WHEN final_risk_score >= 65 THEN 'ORANGE'
        WHEN final_risk_score >= 35 THEN 'YELLOW'
        ELSE 'GREEN'
    END AS severity_level
FROM final_calculations