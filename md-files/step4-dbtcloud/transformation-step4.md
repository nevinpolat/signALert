# 🧠 Step 4 — Intelligence Layer (dbt Cloud)

---

## 📚 Table of Contents

* [Overview](#overview)
* [Why dbt Cloud?](#why-dbt-cloud)
* [System Limitation](#system-limitation-real-world-constraint)
* [Core Intelligence Model](#core-intelligence-model)

  * [1. Geopolitical Risk Layer](#1-geopolitical-risk-layer-)
  * [2. Asset Criticality Layer](#2-asset-criticality-layer-)
  * [3. Base Behaviour Scoring](#3-base-behaviour-scoring-)
  * [4. Risk Context Layer](#4-risk-context-layer-)
  * [5. Kill Chain Classification](#5-kill-chain-classification-)
  * [6. Severity Engine](#6-severity-engine-)
* [Final Output Table](#final-output-table)
* [Real Example](#real-example-important)
* [Key Learning](#key-learning-very-important)
* [Summary](#summary)
* [Architecture Diagrams](#architecture-diagrams)
* [End of Document](#end-of-document)

---

# 🧩 Overview

This is the **final intelligence layer** of the threat detection pipeline.

Earlier stages focused on:

* 📥 collecting raw logs
* 🔎 enriching IP intelligence
* ⚖️ computing base risk signals

👉 This layer transforms everything into **security intelligence decisions**

> ❓ “What is the actual threat, how dangerous is it, and what stage of attack is happening?”

We combine:

* 🌍 Geopolitical context
* 🖥️ Asset importance
* ⚡ Attack behavior patterns
* 🧠 MITRE ATT&CK mapping

👉 Output includes:

* Final risk score (0–100)
* Severity level (GREEN → RED)
* MITRE technique mapping
* SOC-ready classification

---

# ⚙️ Why dbt Cloud?

dbt Cloud is used because it ensures:

| Reason              | Benefit                             |
| ------------------- | ----------------------------------- |
| 🧱 SQL-first design | Easy to read and audit              |
| 🔁 Reproducibility  | Same output every run               |
| 📊 Scalability      | Handles large datasets (10K+ rows)  |
| 🔍 Transparency     | Every transformation is explainable |

---

# ⚠️ System Limitation (Real-world Constraint)

We could NOT fully automate dbt execution via orchestration tools because:

* ❌ dbt Cloud Free Tier does not provide API triggers
* ❌ No programmatic job scheduling access

### 👉 Execution method

Manual run:

```bash
dbt run --select final_threat_intelligence
```

### Environment Setup

* dbt project configured in Cloud
* BigQuery connection via service account JSON
* Scheduled manual execution

---

# 🧠 Core Intelligence Model

The model is built in **4 core stages**

---

## 1. Geopolitical Risk Layer 🌍

Some countries have higher cybersecurity risk profiles.

```sql
WITH geopolitical_risk AS (
    SELECT 'RU' AS country_code, 2.0 AS geo_multiplier UNION ALL
    SELECT 'CN', 2.0 UNION ALL
    SELECT 'KP', 2.5 UNION ALL
    SELECT 'IR', 2.2 UNION ALL
    SELECT 'US', 1.0 UNION ALL
    SELECT 'IN', 1.0
)
```

### 🧠 Meaning

| Country | Risk Level       |
| ------- | ---------------- |
| 🇰🇵 KP | Very High (2.5x) |
| 🇨🇳 CN | High (2.0x)      |
| 🇷🇺 RU | High (2.0x)      |
| 🇮🇷 IR | High (2.2x)      |
| 🇺🇸 US | Baseline (1.0x)  |
| 🇮🇳 IN | Baseline (1.0x)  |

---

## 2. Asset Criticality Layer 🖥️

Different systems have different importance levels.

```sql
asset_criticality AS (
    SELECT 1433 AS port, 'Database' AS asset_type, 2.0 AS importance_factor UNION ALL
    SELECT 5432, 'Database', 2.0 UNION ALL
    SELECT 22, 'Management', 1.8 UNION ALL
    SELECT 3389, 'Management', 1.8 UNION ALL
    SELECT 443, 'Web', 1.1 UNION ALL
    SELECT 80, 'Web', 1.0
)
```

### 🧠 Meaning

| Port | System Type    | Importance |
| ---- | -------------- | ---------- |
| 1433 | Database       | 🔴 High    |
| 5432 | Database       | 🔴 High    |
| 22   | Management     | 🔴 High    |
| 3389 | Remote Desktop | 🔴 High    |
| 443  | Web            | 🟡 Medium  |
| 80   | Web            | 🟢 Low     |

👉 Insight: databases are high-value targets.

---

## 3. Base Behaviour Scoring ⚖️

### 🧮 Computation logic

```
URL risk
+ Attack type risk
+ Abuse blacklist contribution
= base_behavior_score
```

---

### 🔥 URL-based detection

| Pattern                    | Score |
| -------------------------- | ----- |
| phpmyadmin / .env / config | +50   |
| /etc/passwd / cmd.exe      | +50   |
| admin / login / wp-admin   | +20   |

---

### 💣 Attack type scoring

| Attack Type                       | Score |
| --------------------------------- | ----- |
| c2                                | 80    |
| exploit-attempt                   | 70    |
| command-injection                 | 60    |
| sql-injection                     | 50    |
| ddos                              | 40    |
| brute-force / credential-stuffing | 35    |
| xss                               | 25    |
| port-scan                         | 10    |

---

### 🚨 Abuse signal

```
COALESCE(bl.abuse_score, 0) * 0.4
```

👉 Known malicious IPs increase risk weight.

---

## 4. Risk Context Layer 📊

### Final scoring formula

```
final_risk_score =
base_behavior_score
× geo_multiplier
× asset_multiplier
× relevance_multiplier
```

---

### 🔧 Relevance boosts

| Condition                     | Multiplier |
| ----------------------------- | ---------- |
| SQL injection → DB port       | 2.2        |
| brute-force → SSH/RDP         | 1.8        |
| command injection → web ports | 1.5        |

---

### 🧠 Internal traffic rule

| Traffic Type    | Effect                  |
| --------------- | ----------------------- |
| Internal attack | baseline boost (min 60) |
| External attack | normal scoring          |

---

## 5. Kill Chain Classification 🎯

Mapping attacks to MITRE ATT&CK:

| Attack Type     | MITRE Stage         |
| --------------- | ------------------- |
| port-scan       | Network Discovery   |
| brute-force     | Initial Access      |
| sql-injection   | Exploitation        |
| xss             | Exploitation        |
| c2              | Command & Control   |
| exploit-attempt | Remote Exploitation |

---

👉 This converts raw logs into **attack phase intelligence**

---

## 6. Severity Engine 🚨

| Score Range | Severity           |
| ----------- | ------------------ |
| 85–100      | 🔴 RED (Critical)  |
| 65–84       | 🟠 ORANGE (High)   |
| 35–64       | 🟡 YELLOW (Medium) |
| 0–34        | 🟢 GREEN (Low)     |

---

### 🚨 Special rule

```
RED OR (internal_traffic AND score > 70)
```

👉 Internal high-risk activity is escalated automatically.

---

# 📊 Final Output Table

| Field                | Description                   |
| -------------------- | ----------------------------- |
| ip                   | Source IP                     |
| timestamp            | Event time                    |
| attack_type          | Attack classification         |
| dst_port             | Target port                   |
| url                  | Request URL                   |
| country              | Geo location                  |
| base_behavior_score  | Initial risk score            |
| geo_mult             | Geopolitical multiplier       |
| asset_mult           | Asset importance multiplier   |
| relevance_multiplier | Context boost                 |
| final_risk_score     | Final score (0–100)           |
| mitre_technique      | ATT&CK mapping                |
| severity_level       | GREEN / YELLOW / ORANGE / RED |

---

# 🔴 Real Example (Important)

| Metric | Value               |
| ------ | ------------------- |
| IP     | 7.165.105.16        |
| Attack | brute-force         |
| Port   | 443                 |
| URL    | phpmyadmin endpoint |

### Output

| Field            | Result             |
| ---------------- | ------------------ |
| final_risk_score | 93.5               |
| severity         | 🔴 RED             |
| MITRE            | T1110: Brute Force |
| Alert            | TRUE 🚨            |

---

# 🧠 Key Learning (Very Important)

This layer demonstrates:

* Security is **context-driven**, not rule-only
* Geography + asset context dramatically changes risk
* Attack behavior must be interpreted over time
* Explainability is essential for SOC teams

---

# 🧩 Summary

This Intelligence Layer transforms:

> raw logs → contextual security intelligence → SOC decisions

👉 It is the **brain of the detection system**

---

# 🏗️ Architecture Diagrams

## 1. High-Level Pipeline Diagram

```mermaid
flowchart LR
A[Raw Logs] --> B[dbt Models]
B --> C[Enrichment Layer]
C --> D[Risk Scoring Engine]
D --> E[Intelligence Layer]
E --> F[SOC Dashboard]
F --> G[Incident Response]
```

---

## 2. Data Flow Diagram

```mermaid
flowchart TD
A[Cybersecurity Events] --> B[Geo Enrichment]
A --> C[Asset Mapping]
A --> D[Blacklist Scoring]

B --> E[Base Behavior Score]
C --> E
D --> E

E --> F[Risk Context Layer]
F --> G[Kill Chain Mapping]
G --> H[Severity Engine]
H --> I[Final Threat Intelligence Table]
```

---

# 🧾 End of Document

This completes the transformation from raw logs into **actionable security intelligence**.

---
