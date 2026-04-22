# 🟧 STEP 2 — DETECTION LAYER (Threat Intelligence Fusion Engine)

---

# 🧠 Where we are in the system

After Step 1 (Ingestion Layer), we had:

* 📁 Raw cybersecurity logs (Dataset A)
* 📁 Abuse blacklist (Dataset B)

After Step 2 (Scoring Layer), we had:

* ⚙️ Risk scores per event
* 📊 Structured security signals

---

## 🧩 NOW WE ENTER A NEW STAGE

> 🟧 **Detection Layer = Combining intelligence from TWO WORLDS**

---

# 🎯 What this step actually does

We now solve a bigger problem:

> “Which IPs are the most dangerous globally — not just per dataset?”

---

## 🧠 Key Idea

We combine:

| Dataset | Meaning                | Priority Signal |
| ------- | ---------------------- | --------------- |
| A       | Real-time network logs | Behavioral risk |
| B       | Global blacklist       | Known attackers |

---

# ⚙️ OUTPUT TABLE CREATED

```sql id="a8x1k9"
signalert-id.cyber_security.threat_intel_final
```

---

## 🧠 What this table represents

This is the **GLOBAL THREAT RANKING TABLE**

It answers:

> “Which IPs should SOC analysts look at FIRST?”

---

# 🧩 Core Concept: Ranking System

Instead of treating all data equally, we do:

### 📊 PRIORITISATION

* Dataset A → ranked by `risk_score`
* Dataset B → ranked by `abuse_score`

---

# 🔄 STEP-BY-STEP LOGIC

---

# 🟦 STEP 1 — Rank Dataset A (Behavioural Threats)

```sql id="a1d9qp"
SELECT 
    ip,
    risk_score,
    NULL AS abuse_score,
    'A' AS source_data,
    ROW_NUMBER() OVER (ORDER BY risk_score DESC) as rank_in_source
FROM stg_cybersecurity_scored
```

---

## 🧠 What this means

We are saying:

> “Sort all suspicious activity from most dangerous → least dangerous”

---

## 📊 Example Output

| IP              | Risk Score | Rank |
| --------------- | ---------- | ---- |
| 240.231.102.167 | 90         | 1    |
| 93.99.2.151     | 85         | 2    |
| 209.40.178.54   | 85         | 3    |

---

## 🧠 Interpretation

These are:

* high-risk behavioral threats
* detected from live network activity

---

# 🟥 STEP 2 — Rank Dataset B (Known Attackers)

```sql id="b7k3lm"
SELECT 
    ip_address,
    NULL AS risk_score,
    abuse_score,
    'B' AS source_data,
    ROW_NUMBER() OVER (ORDER BY abuse_score DESC) as rank_in_source
FROM abuse_blacklist
```

---

## 🧠 What this means

We are saying:

> “Sort known malicious IPs by severity”

---

## 📊 Example Output

| IP            | Abuse Score | Rank |
| ------------- | ----------- | ---- |
| 121.229.41.12 | 100         | 1    |
| 46.151.178.13 | 100         | 2    |
| 92.118.39.76  | 100         | 3    |

---

## 🧠 Interpretation

These are:

* globally known attackers
* confirmed malicious sources

---

# 🔗 STEP 3 — UNION (MERGING BOTH WORLDS)

```sql id="c9x0zz"
UNION ALL
```

---

## 🧠 What happens here

We combine:

* Dataset A → behavior-based threats
* Dataset B → reputation-based threats

Into ONE unified stream.

---

# 📊 FINAL STRUCTURE BEFORE SCAN DAY LOGIC

| ip | risk_score | abuse_score | source_data | rank_in_source |
| -- | ---------- | ----------- | ----------- | -------------- |
| A  | 90         | NULL        | A           | 1              |
| B  | NULL       | 100         | B           | 1              |

---

# 📅 STEP 4 — SCAN DAY BATCHING LOGIC

Now comes the MOST IMPORTANT PART:

> 🧠 We simulate real SOC daily processing

---

## 🎯 Goal

Instead of processing everything at once:

We split into:

* 📅 scan_day = 1 → Day 1 batch
* 📅 scan_day = 2 → Day 2 batch
* ...
* 📅 scan_day = 11 → Final batch

---

## ⚙️ SQL LOGIC

```sql id="d2k9ab"
CASE
    WHEN source_data = 'A' THEN CEIL(rank_in_source / 910.0)
    WHEN source_data = 'B' THEN CEIL(rank_in_source / 90.0)
END AS scan_day
```

---

# 🧠 WHY THESE NUMBERS MATTER

## Dataset A (910 rows per day)

* Real traffic logs
* Larger dataset
* Slowly processed

---

## Dataset B (90 rows per day)

* Smaller blacklist
* Faster ingestion
* High priority

---

## 🧩 Interpretation

| Dataset | Batch size | Reason           |
| ------- | ---------- | ---------------- |
| A       | 910/day    | High volume logs |
| B       | 90/day     | Critical threats |

---

# 📊 FINAL OUTPUT TABLE

```sql id="e8v4pm"
threat_intel_final
```

---

## 🧾 Example Output

| ip              | risk_score | abuse_score | source | scan_day |
| --------------- | ---------- | ----------- | ------ | -------- |
| 240.231.102.167 | 90.0       | NULL        | A      | 1        |
| 93.99.2.151     | 85.0       | NULL        | A      | 1        |
| 209.40.178.54   | 85.0       | NULL        | A      | 1        |
| 144.66.33.214   | 80.0       | NULL        | A      | 1        |

---

# 🧠 What scan_day really means

## Simple explanation:

> 🟦 scan_day = “When this threat is processed in SOC timeline”

---

## Real-world analogy:

| scan_day | SOC meaning         |
| -------- | ------------------- |
| Day 1    | Top priority alerts |
| Day 2    | Secondary threats   |
| Day 10+  | Low urgency backlog |

---

# 🧠 Key Insight

This step is NOT about scoring anymore.

It is about:

> 🟧 “WHO GETS INVESTIGATED FIRST”

---

# 📊 System Transformation

## BEFORE (Step 2 scoring)

* Individual risk scores

## AFTER (Detection layer)

* Ranked global threat intelligence
* Time-based processing simulation
* SOC prioritisation model

---

# 🧩 Final Mental Model

```text id="f1x8qz"
Raw Data
   ↓
Risk Scoring (Step 2)
   ↓
Ranking (This Step)
   ↓
SOC Investigation Queue
```

---

# 🚨 Why this step is powerful

This is what real SOC teams do:

* They DO NOT investigate everything
* They prioritize based on:

  * risk score
  * reputation score
  * urgency

---

# ➡️ Next Step Preview

Next we move to:

> 🌍 **Enrichment Layer (Kestra + API intelligence)**
→ [Enrichment Layer](../step3-kestra/enrichment-step3.md)
Where each IP becomes:

* geo-located 🌍
* reputation-scored 🚨
* context-enriched 🧠

---
