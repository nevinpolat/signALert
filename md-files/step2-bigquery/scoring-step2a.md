# 🟨 STEP 2 — THREAT SCORING LAYER (BigQuery)

---

# 🧠 Where we are in the system

After **Step 1 (Ingestion Layer)**:

* We already loaded raw cybersecurity logs into BigQuery
* Data is still **unprocessed and untrusted**

Now we move to:

> ⚙️ **Step 2 = Turning raw logs into measurable threat intelligence**

---

# 🎯 Goal of Step 2

We want to answer:

> “How dangerous is each network event?”

So instead of raw logs like:

```text
IP accessed /login page
```

We now produce:

```text
Risk Score = 0 → 100
```

---

# 🧩 Mental Model (Very Important)

Think of this step like a **security scoring machine**:

| Input    | Process     | Output     |
| -------- | ----------- | ---------- |
| Raw logs | Rule engine | Risk score |

---

# 🏗️ Output Table Created

We create a new BigQuery table:

```sql
signalert-id.cyber_security.stg_cybersecurity_scored
```

---

## 📌 What this table represents

> This is the **first intelligence layer** of SignALert.

It transforms logs into:

* structured signals
* weighted risk components
* final threat score

---

# ⚙️ FULL SQL LOGIC (WHAT IT DOES)

We use a **multi-component scoring model**.

Instead of one rule, we combine multiple security signals.

---

# 🧠 SCORING MODEL BREAKDOWN

---
# 📈 Scoring Model

| Behaviour       | Condition         | Score Impact |
| --------------- | ----------------- | ------------ |
| SSH Access      | Port 22 detected  | +10          |
| Suspicious URL  | `/phpmyadmin`     | +15          |
| Blacklist Match | IP in AbuseIPDB   | +30          |
| Geo Anomaly     | High-risk country | +20          |

### Risk Levels

| Score Range | Severity | SignALert| 
| ----------- | -------- |--------  | 
| 0–20        | Low      | Green    | 
| 21–50       | Medium   | Yellow   | 
| 51–80       | High     | Orange   | 
| 80+         | Critical | Red      | 


We calculate 5 independent risk components:

---

# 🟥 1. URL Threat Score (Max 20)

## 🧠 What it detects

Attacks hidden in URLs.

### Example suspicious URLs:

* `/phpmyadmin`
* `/config`
* `/admin`
* `/login`

---

## 🔍 SQL Logic

```sql
CASE
  WHEN REGEXP_CONTAINS(LOWER(url), r'phpmyadmin|config') THEN 20
  WHEN REGEXP_CONTAINS(LOWER(url), r'admin|login') THEN 10
  ELSE 0
END
```

---

## 🚨 Example

```text
https://webmail.corp/phpmyadmin?id=123
```

👉 Score: **20 (high risk)**

---

# 🟧 2. Port Risk Score (Max 15)

## 🧠 What it detects

Unusual or dangerous service ports.

---

## Common security ports:

| Port | Meaning                    |
| ---- | -------------------------- |
| 22   | SSH (remote login)         |
| 3389 | Remote Desktop             |
| 445  | SMB (Windows file sharing) |

---

## 🔍 SQL Logic

```sql
CASE
  WHEN dst_port IN (22, 3389, 445) THEN 15
  WHEN dst_port IN (80, 443) THEN 2
  ELSE 5
END
```

---

## 🚨 Example

```text
dst_port = 445
```

👉 Score: **15 (suspicious access)**

---

# 🟥 3. Attack Type Score (MOST IMPORTANT — Max 45)

## 🧠 Why this matters most

This is the **security classification layer**.

It directly tells us:

> “What kind of attack is happening?”

---

## 🔥 Attack hierarchy

| Attack Type          | Score |
| -------------------- | ----- |
| c2 (command control) | 45    |
| exploit-attempt      | 40    |
| sql-injection        | 30    |
| xss                  | 25    |
| ddos                 | 25    |
| brute-force          | 20    |
| port-scan            | 15    |

---

## 🚨 Example

```text
attack_type = sql-injection
```

👉 Score: **30**

---

# 🟨 4. Traffic Volume Score (Max 10)

## 🧠 What it detects

Abnormal data usage patterns.

---

## Logic

```sql
CASE
  WHEN bytes_sent + bytes_received > 100000 THEN 10
  WHEN bytes_sent + bytes_received > 50000 THEN 5
  ELSE 0
END
```

---

## 🚨 Example

```text
bytes_sent = 80000
bytes_received = 30000
```

Total = 110,000 → **10 points**

---

# 🟩 5. Confidence Score (Max 10)

## 🧠 What it means

We use dataset label:

| Label | Meaning             |
| ----- | ------------------- |
| 1     | Confirmed malicious |
| 0     | Benign              |

---

## Logic

```sql
CASE WHEN label = 1 THEN 10 ELSE 0 END
```

---

## 🚨 Example

If:

```text
label = 1
```

👉 Add **10 points**

---

# 🧮 FINAL RISK SCORE (MOST IMPORTANT PART)

Now we combine everything:

---

## 🧠 Formula

```sql
risk_score =
(url_score +
 port_score +
 attack_score +
 volume_score +
 confidence_score)
```

---

## ⚠️ Special Rule (VERY IMPORTANT)

We apply **internal traffic penalty**:

```sql
CASE WHEN is_internal_traffic THEN 0.8 ELSE 1.0 END
```

---

## 🧠 Why?

Internal traffic is:

* usually safer
* but still can be compromised

So we reduce weight slightly.

---

## 🧮 FINAL FORMULA

```sql
risk_score =
SUM(all_scores) * internal_multiplier
```

---

# 📊 Example Row Analysis 

---

## 🧾 Row 1

```text
ip: 3.61.39.53
url: webmail.corp/manager/html
attack_type: benign
```

---

### Scores:

| Component    | Value |
| ------------ | ----- |
| url_score    | 0     |
| port_score   | 0     |
| attack_score | 5     |
| volume_score | 0     |
| confidence   | 0     |

---

### Final:

```text
risk_score = 4.0
```

---

## 🧾 Row 2

```text
ip: 101.193.197.181
```

* benign traffic
* medium ports
* no attack signals

👉 Score: **4.0**

---

## 🧾 Row 3

```text
ip: 179.165.178.150
url: api.service.io/dashboard
```

Still benign → low risk

👉 Score: **4.0**

---

# 🧠 Key Insight

Even though rows are labeled **benign**, we still compute risk.

👉 This is important because:

> 🚨 Many real attacks are mislabeled or hidden inside “normal” traffic.

---

# ⚙️ BigQuery Optimization 
```sql
CLUSTER BY attack_type, ip
```

## 🧠 Why clustering matters

It improves:

* search speed
* filtering performance
* analytics queries

---

## Example benefit:

Instead of scanning 10,000 rows:

👉 BigQuery only scans relevant attack groups

---

# 🧠 Final Mental Model

After Step 2:

```
Raw logs
   ↓
Security signals
   ↓
Weighted scoring
   ↓
Risk intelligence table
```

---

# 📌 What we achieved in Step 2

We transformed:

### BEFORE:

* raw logs
* unreadable events

### AFTER:

* structured risk scores
* security intelligence layer
* ranked threat signals

---

# ➡️ Next Step Preview

Now that every event has a **risk score**, the next step is:

> 🌍 Step 2 PART B — MERGE Layer (raw data + AbuseIPDB blacklist )
→ [Detection Layer](../step2-bigquery/detection-step2b.md)
Where we ask:

> “Can we sort the IP s with high risk  and merge DatasetA & DatasetB blacklist?”

---
