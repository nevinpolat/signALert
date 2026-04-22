# 🟦 STEP 1 — INGESTION LAYER (KESTRA)

---

# 🧠 What is the Ingestion Layer?

The **Ingestion Layer** is the *starting point* of the entire SignALert system.

Think of it like this:

> 📥 “This is where raw security data enters the system before anything is cleaned, scored, or analyzed.”

---

## 🧩 Mental Model (Very Important)

Imagine a **security control room**:

| Real-world concept | SignALert equivalent |
| ------------------ | -------------------- |
| CCTV footage       | Cybersecurity logs   |
| Police watchlist   | Abuse blacklist      |
| Recording system   | BigQuery ingestion   |

---

# 📦 Data Sources (REAL INPUTS)

We have **two main datasets** entering the system.

---

# 📁 1. Cybersecurity Logs (MAIN DATASET)

## 📌 Source

Downloaded from Kaggle:

🔗 https://www.kaggle.com/datasets/dhrubangtalukdar/cybersecurity-threat-detection-dataset/data

---

## 📊 Dataset Size

* 📦 ~10,000 rows
* 📁 File name: `Cybersecurity.csv`

---

## 🧠 What this dataset represents

This is **network activity data** — basically everything happening inside a network:

* who connected
* where they connected
* what they accessed
* how much data was transferred

---

## 🧾 Column Breakdown (VERY IMPORTANT)

| Column              | Meaning              | Simple Explanation    |
| ------------------- | -------------------- | --------------------- |
| timestamp           | When event happened  | Time of activity      |
| src_ip              | Source IP            | Who is acting         |
| dst_ip              | Destination IP       | Who is targeted       |
| src_port            | Source port          | Sender port           |
| dst_port            | Destination port     | Target service        |
| protocol            | TCP/UDP              | Communication type    |
| bytes_sent          | Data sent            | Upload size           |
| bytes_received      | Data received        | Download size         |
| user_agent          | Browser/app          | What tool was used    |
| url                 | Accessed website     | What was visited      |
| is_internal_traffic | Internal vs external | Inside company or not |
| label               | 0/1                  | benign or malicious   |
| attack_type         | Type of attack       | e.g. brute force      |

---

## 📌 Example Record (REALISTIC)

```text
timestamp: 2025-10-01 00:27:21  
src_ip: 122.119.194.175  
dst_ip: 175.140.78.230  
src_port: 36097  
dst_port: 443  
protocol: TCP  
bytes_sent: 70933  
bytes_received: 21935  
user_agent: Chrome Browser  
url: /phpmyadmin?id=114701  
label: 0 (benign)
```

---

## 🚨 Why this row is interesting

Even though it's labeled **benign**, we can already see:

* `/phpmyadmin` → admin interface (high-risk target)
* External IP communication
* Suspicious pattern

👉 This is exactly what our system will later detect.

---

# 📁 2. Abuse Blacklist Dataset

## 📌 File: `Abuse_blacklist.csv`

* ~100 rows
* Contains **known malicious IPs**

---

## 🧠 What this dataset represents

This is like a:

> 🚨 “global criminal IP watchlist”

It tells us:

* which IPs are dangerous
* where they are located
* when they were reported

---

## 🧾 Column Breakdown

| Column           | Meaning        | Explanation         |
| ---------------- | -------------- | ------------------- |
| ip_address       | Malicious IP   | Known attacker      |
| abuse_score      | Severity score | 0–100 risk level    |
| country_code     | Country        | Origin of attack    |
| last_reported_at | Last activity  | When it was flagged |
| date             | Record time    | Logging timestamp   |

---

## 🚨 Example Record

```text
ip_address: 121.229.41.12  
abuse_score: 100  
country_code: CN  
last_reported_at: 2026-04-17  
```

---

## 🧠 What this means

This IP is:

* Confirmed malicious
* Already reported
* High confidence threat

👉 This becomes a **high-priority signal** in our pipeline.

---

# ⚙️ How Ingestion Works (Kestra)

Now we connect everything using:

> ⚙️ `cybersecurity_ingestion.yaml`

This file (inside repo) controls the ingestion workflow.

---

## 🧠 What Kestra does here

Kestra acts like a **pipeline robot scheduler**.

It:

1. Loads datasets
2. Moves them into BigQuery
3. Prepares them for scoring

---

## 🔄 Ingestion Flow (Visual)

```mermaid
graph TD
A[📁 Cybersecurity.csv] --> C[⚙️ Kestra Pipeline]
B[📁 Abuse_blacklist.csv] --> C
C --> D[📦 BigQuery Staging Tables]
```

---

# 🏗️ What happens inside Kestra (Step-by-step)

## 🔹 Step 1 — Load CSV Files

Kestra reads:

* Cybersecurity dataset
* Abuse blacklist dataset

---

## 🔹 Step 2 — Validate Data

Checks:

* Missing values
* Column structure
* File format consistency

---

## 🔹 Step 3 — Load into BigQuery

Data is inserted into:

* `cybersecurity`
* `abuse_blacklist`

---

## 🔹 Step 4 — Make Data Ready for Scoring

At this point:

* No scoring yet
* No enrichment yet
* Only clean structured data

---

# 🧠 Why this step is important

This step is critical because:

### ❌ Without ingestion:

* No data exists in system
* No analysis possible

### ✅ With ingestion:

* System becomes “alive”
* Pipeline can start reasoning

---

# 📌 Key Insight

> Ingestion does NOT analyze anything.
> It ONLY prepares raw material for intelligence building.

---

# 🧩 Simple Summary

At the end of Step 1:

### You now have:

* ✔ Cybersecurity logs in BigQuery
* ✔ Blacklist IP data loaded
* ✔ Structured datasets ready
* ✔ Kestra pipeline initialized

---

# 🧠 Mental Model to Remember

Think of Step 1 as:

> 🏭 “Raw materials entering a factory”

Nothing is built yet —
but everything is ready to be processed.

---

# ➡️ Next Step Preview

Next stage will be:

> 🟨 **Step 2 — Scoring Engine (Turning raw logs into risk signals)**
→ [Scoring Layer](../step2-bigquery/scoring-step2a.md)

Where we start asking:

> “Is the IP knows as normal or dangerous?”

---
