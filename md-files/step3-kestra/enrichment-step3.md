# 🌍 STEP 3 — ENRICHMENT LAYER (Threat Intelligence Context Expansion)

---

# 🧠 Where we are in the system

After Step 2 (Scoring Layer and Detection Layer), we already had:

* 📊 Ranked IPs (Dataset A + B merged)
* ⚖️ Risk scores + abuse scores
* 📅 scan_day batching system

---

## 🟩 NOW WE MOVE TO THE MOST HUMAN STEP

> 🌍 **Enrichment Layer = Adding REAL-WORLD CONTEXT to IPs**

---

# 🎯 What is the purpose of this step?

Up to now:

| Stage  | Output                     |
| ------ | -------------------------- |
| Step 1 | Raw logs                   |
| Step 2 | Risk scores                |
| Step 3 | 🌍 Real-world intelligence |

---

## 🧠 Simple idea:

> “An IP address is useless until you know WHERE and WHO it belongs to.”

---

# ⚙️ ORCHESTRATION TOOL: KESTRA

This step is fully automated using:

> ⚙️ `threat-intel-enrichment` (Kestra Flow)

---

## 🧩 What Kestra does here

Kestra acts like a **SOC automation engine**:

It:

1. Extracts selected threats
2. Calls external intelligence APIs
3. Enriches IPs with metadata
4. Loads enriched data back into BigQuery

---

# 🔄 FULL PIPELINE FLOW

```mermaid id="enrich_flow_01"
flowchart TD
A[📦 BigQuery: threat_intel_final] --> B[⚙️ Kestra Extract Task]
B --> C[🐍 Python Enrichment Script]
C --> D[🌍 IPinfo API Calls]
D --> E[📄 enriched_data.csv]
E --> F[📦 BigQuery Load]
F --> G[🧠 enriched_threat_intel Table]
```

---

# 📥 STEP 1 — DATA EXTRACTION (BigQuery)

```sql id="extract_ips"
SELECT *
FROM threat_intel_final
WHERE scan_day = {{ inputs.scan_day }}
```

---

## 🧠 What this means

We are saying:

> “Only process ONE day of threats at a time.”

---

## 📌 Why scan_day matters

This simulates real SOC behaviour:

| Day | Meaning                  |
| --- | ------------------------ |
| 1   | First alert batch        |
| 2   | Next investigation cycle |
| 6   | Current SOC workload     |

---

# 🐍 STEP 2 — PYTHON ENRICHMENT ENGINE

This is the **core intelligence layer**

---

## 🧠 What this script does

For every IP:

1. Sends request to IPinfo
2. Receives location + organization data
3. Merges it with risk data
4. Writes enriched CSV

---

# 🌍 IPINFO API (KEY INTELLIGENCE SOURCE)

```text id="ipinfo_example_01"
https://ipinfo.io/{ip}/json?token=API_KEY
```

---

## 📊 Example API Response

```json id="ipinfo_response_01"
{
  "ip": "92.65.52.63",
  "city": "Amsterdam",
  "region": "North Holland",
  "country": "NL",
  "loc": "52.3740,4.8897",
  "org": "KPN B.V.",
  "timezone": "Europe/Amsterdam"
}
```

---

## 🧠 What we learn from this

This IP:

* 📍 Located in Netherlands
* 🏢 Belongs to KPN (telecom provider)
* 🕒 Timezone identified
* 🌐 Network provider identified

---

# ⚠️ IMPORTANT REAL-WORLD LIMITATION

## 🚨 AbuseIPDB issue

You encountered:

> ❌ HTTP 429 — Too Many Requests

---

## 🧠 Why this happened

AbuseIPDB free tier allows:

* ~1000 IP checks per day

But your pipeline:

* processes large batches
* hits API limits quickly

---

## 🧩 Decision made in system design

👉 Only IPinfo is used in enrichment layer

Because:

* stable API
* sufficient metadata
* no daily hard blocking (within your usage)

---

# 📊 STEP 3 — DATA TRANSFORMATION

We build:

> 📄 `enriched_data.csv`

---

## 🧾 FINAL ENRICHED STRUCTURE

| Field       | Meaning        |
| ----------- | -------------- |
| ip          | Target IP      |
| risk_score  | From Step 2    |
| abuse_score | From blacklist |
| source_data | A or B         |
| scan_day    | Batch number   |
| hostname    | Reverse DNS    |
| city        | Location       |
| region      | State/province |
| country     | Country code   |
| loc         | Coordinates    |
| org         | ISP / company  |
| postal      | ZIP code       |
| timezone    | Time zone      |
| anycast     | Network type   |

---

# 🧠 STEP 4 — LOAD BACK INTO BIGQUERY

```sql id="load_bigquery_enrich"
destinationTable:
signalert-id.cyber_security.enriched_threat_intel
```

---

## 🧠 What happens here

We store:

> 🌍 “Now each IP has REAL WORLD IDENTITY”

---

# 📊 SAMPLE OUTPUT (REAL DATA)

---

## 🧾 ROW 801

```text id="row_801"
ip: 83.84.41.22
risk_score: 15.0
city: Delft
country: NL
org: Vodafone Libertel B.V.
```

---

## 🧠 Interpretation

This is:

* 📍 Netherlands-based IP
* 🏢 Telecom provider
* ⚠️ Low risk score

---

## 🧾 ROW 803 (IMPORTANT CASE)

```text id="row_803"
ip: 98.142.252.243
abuse_score: 100
country: NL
org: HZ Hosting Ltd
```

---

## 🚨 Interpretation

This is:

* Known malicious IP (Dataset B)
* High abuse score = 100
* Hosting provider (possible abuse infrastructure)

---

# 🧠 WHY THIS STEP IS CRITICAL

Without enrichment:

> “IP = 98.142.252.243 (meaningless)”

With enrichment:

> “IP belongs to hosting provider in Amsterdam + known abuse source”

---

# 🧩 SYSTEM TRANSFORMATION

## BEFORE enrichment

```text id="before_enrich"
IP → Risk Score → Nothing else
```

---

## AFTER enrichment

```text id="after_enrich"
IP → Risk Score → Location → ISP → Context → Threat Intelligence
```

---

# 🧠 KEY INSIGHT (VERY IMPORTANT)

This step does NOT detect threats.

It answers:

> 🌍 “WHERE does this threat come from?”

---

# ⚙️ ENGINEERING DECISIONS

## 1. Batch processing via scan_day

* avoids API overload
* simulates SOC daily cycles

---

## 2. CSV intermediate storage

* simple
* reliable
* easy BigQuery ingestion

---

## 3. External API isolation

* prevents pipeline failure
* allows retry handling

---

# 🚨 LIMITATION (REAL SYSTEM CONSTRAINT)

| API       | Issue                  |
| --------- | ---------------------- |
| AbuseIPDB | Rate limit (429 error) |
| IPinfo    | Stable                 |

---

# 🧠 FINAL MENTAL MODEL

```text id="mental_model_enrich"
Raw IP
   ↓
Risk Score
   ↓
Global Intelligence (IPinfo)
   ↓
Enriched Threat Record
   ↓
SOC-Ready Dataset
```

---

# 📌 WHAT WE ACHIEVED IN STEP 3

We transformed:

### BEFORE:

* numbers + scores

### AFTER:

* geographic intelligence
* ISP identification
* real-world context

---

# ➡️ NEXT STEP PREVIEW

Next step is:

> 📊 **dbt Transformation Layer (Final Intelligence Model)**
→ [Transformation Layer](../step4-dbtcloud/transformation-step4.md)

Where we will:

* combine everything
* create final severity levels
* generate the dataset for SOC dashboard

---
