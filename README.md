# 🚨 SignALert Threat Intelligence Pipeline

A modern, containerised **Threat Intelligence & SOC Dashboard pipeline** powered by Google Cloud, Kestra orchestration, dbt transformations, and Streamlit visualization.

# 📚 Table of Contents

* [Overview](#-overview)
* [Problem Statement](#-problem-statement)
* [Solution](#-solution)
* [Why SignALert?](#why-signalert)
* [Key Features](#-key-features)

* [🧰 Tech Stack](#-tech-stack)
* [🏗️ Architecture Overview](#-architecture-overview)
* [Dataset Structure](#dataset-structure)
* [🔄 Data Flow](#-data-flow)
* [Repository Structure](#repository-structure)
* [🚀 Getting Started](#-getting-started)

  * [1. Prerequisites](#1-prerequisites-installation)
  * [2. Google Cloud Setup](#2-google-cloud-platform-gcp-setup)
  * [3. External APIs](#3-external-api-keys)
  * [4. Clone Repository](#4-cloning-the-repository)
  * [5. Local Environment Setup](#5-local-environment-setup-python--uv)
  * [6. Environment Configuration](#6-environment-configuration)
* [▶️ Running the Pipeline](#️-running-the-pipeline)
* [Pipeline Phases](#pipeline-phases)

* [📊 Streamlit Dashboard](#-Streamlit-dashboard)
* [🛠️ Troubleshooting](#️-troubleshooting)
* [🔮 Future Improvements](#-future-improvements)
---




# 📌 Overview

**SignALert** is a lightweight, rule-based **Threat Intelligence Pipeline** designed for learners and practitioners in:

* Cyber Security
* Data Engineering
* Cloud Platforms (GCP, BigQuery)
* Data Orchestration & Observability

It simulates a **Security Operations Centre (SOC)** workflow by ingesting logs, scoring threats, enriching data with external intelligence, and visualising results in a real-time dashboard.

---

# 🚨 Problem Statement

Security analysts face **alert fatigue** due to:

* Thousands of daily logs
* High false-positive rates
* Difficulty identifying real threats quickly

### ❗ Core Question

> How can we detect real threats without complex AI systems?

---

# 💡 Solution

SignALert applies **transparent, rule-based logic**:

1. **Data Collection**

   * Ingest network logs (`.csv`)  - 10000 rows
   * Import known AbuseIPDB  blacklists reputation data - 1000 rows


2. **Threat Scoring**

   * Assign risk scores based on behaviours:

     * Suspicious ports (e.g. SSH/22)
     * Malicious endpoints (e.g. `/phpmyadmin`)

3. **Enrichment**

   * Use external APIs:

     * IPinfo                    - 10000 rows
        * Add geolocation data

4. **Ranking & Classification**

   * Prioritise threats
   * Map activity to **Cyber Kill Chain stages**

---


# 🛡️ Why SignALert?

SignALert helps SOC teams by:

* Reducing alert noise
* Highlighting critical threats first
* Automating enrichment workflows
* Providing explainable scoring logic
* Enabling real-time monitoring

---
# ⚙️ Key Features

* 🔄 **Automated IP Enrichment**
* 📊 **Transparent Rule-Based Scoring**
* 🚨 **Threat Prioritisation Engine**
* 🌍 **Geo + Reputation Intelligence**
* 📡 **Real-Time Security Operations Center(SOC) Dashboard**
---
# 🏗️ Architecture Overview
---

# 🧰 Tech Stack

| Layer            | Technology        |
| ---------------- | ----------------- |
| Data Warehouse   | Google BigQuery   |
| Orchestration    | Kestra            |
| Transformation   | dbt               |
| Dashboard        | Streamlit         |
| Containerisation | Docker            |
| Package Manager  | uv                |
| External APIs    | IPinfo            |

---



# 📁 Dataset Structure

| Dataset            | Type      | Description           |
| ------------------ | --------- | --------------------- |
| Cybersecurity Logs | Input     | Network activity logs |
| Abuse Blacklist    | Input     | Known malicious IPs   |
| Staging Table      | Processed | Cleaned log data      |
| Enriched Table     | Processed | API-augmented threats |
| Final Table        | Output    | Ranked intelligence   |

---


# 🔄 Pipeline Flow

This pipeline integrates orchestration (Kestra), data warehousing (BigQuery), transformation (dbt), and visualisation (Streamlit) to deliver a scalable and efficient security intelligence workflow.
## 📊 Pipeline Phases

| Phase            | Component   | Output            |
|------------------|------------|-------------------|
| Ingestion        | CSV Upload | Raw Logs          |
| Staging          | BigQuery   | Structured Data   |
| Scoring          | SQL Rules  | Risk Scores       |
| Enrichment       | API Calls  | Contextual Data   |
| Transformation   | dbt        | Final Model       |
| Visualisation    | Streamlit  | SOC Dashboard     |


---

## 🧭 Step-by-Step Flow

### **Step 1: Kestra – Ingestion**
The pipeline begins with Kestra, which orchestrates the ingestion process:
- Raw logs and blacklist CSV files are collected
- Data is loaded into BigQuery for downstream processing

📎 For more details, see: [Ingestion](md-files/step1-kestra/ingestion-step1.md)

---

### **Step 2: BigQuery – Processing**
Data is processed and prepared for analysis:
- Rule-based scoring is applied  
  → [Scoring Layer](md-files/step2-bigquery/scoring-step2a.md)
- Detection logic combines two datasets:
  - Dataset A: 910 rows  
  - Dataset B: 90 rows  
- A `scan_day` field is added for temporal tracking

📎 For more details, see: [Detection](md-files/step2-bigquery/detection-step2b.md)

---

### **Step 3: Kestra – Enrichment**
Data is enriched using external APIs to provide additional context:
- IP reputation
- Geolocation
- Organisation details

📎 For more details, see: [Enrichment Layer](md-files/step3-kestra/enrichment-step3.md)

---

### **Step 4: dbt Cloud – Transformation**
The enriched data is transformed into a final intelligence model:
- dbt builds structured, analytics-ready datasets
- Business logic and transformations are applied

📎 For more details, see: [Transformation Layer](md-files/step4-dbtcloud/transformation-step4.md)

---

### **Step 5: Streamlit – Visualisation**
The final stage presents the processed data:
- A Streamlit dashboard displays ranked threats
- Enables SOC teams to monitor and investigate insights


## 🧱 High-Level Architecture
```mermaid

flowchart TD


A[Cybersecurity- Dataset A] --> B[BigQuery Staging Layer]
C[Blacklist Feed - Dataset B] --> B

B --> D[Unified Threat Model<br>risk_score + abuse_score]

D --> E[scan_day Batch Engine<br>910 A / 90 B]

E --> F[Kestra Orchestration Layer]

F --> G[IPinfo API]

G --> I[dbt Intelligence Layer]

I --> J[final_threat_intelligence]

J --> K[Streamlit SOC Dashboard]

```

---

# 📦 Repository Structure


```bash
SignALert/
├
├── bq-queries/                # BigQuery SQL (scoring, detection)
├── dashboard/                 # Streamlit SOC dashboard
├── kestra/                    # Kestra pipelines
├── md-files/                  # Documentation
├── security_project/          # dbt project
│── .env_template # Environment variables
│
├── abuse_blacklist.csv        # Dataset B (malicious IPs)
├── cybersecurity.csv          # Dataset A (network logs)
│
├── docker-compose.yaml        # Containers setup
├── download_data.ipynb        # Data prep notebook
├├── pyproject.toml             # Dependencies
├── signALert.md               # Project overview

```


---

# 🚀 Getting Started

## 1. Prerequisites (Installation)

### 🐳 Docker (The Engine)

Docker runs Kestra and the dashboard in isolated environments.

#### Ubuntu

```bash
sudo apt update && sudo apt install docker.io docker-compose -y
sudo usermod -aG docker $USER  # Logout and log back in
```

#### Windows / Mac

* Install **Docker Desktop**

---

### ⚡ UV (Python Package Manager)

Fast Python dependency manager.

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

---

## 2. Google Cloud Platform (GCP) Setup

### Steps

1. Create a project:

   * Name: **`threat-intel-project`**

2. Enable:

   * BigQuery API

3. Create Service Account:

* Navigate to:

  * **IAM & Admin → Service Accounts**

* Assign roles:

  * BigQuery Admin
  * Storage Admin *(or Owner)*

* Create JSON key:

  * Rename to:

```bash
service-account-google.json
```

* Place in project root

> ⚠️ *Do NOT push this file to GitHub*

---

## 3. External API Keys

Sign up for free tiers:

* **AbuseIPDB** → IP reputation scoring
* **IPinfo** → Geolocation & organization enrichment

---
## 4: dbt Cloud Setup

1. Create account at getdbt.com
2. Connect GitHub repo
3. Link BigQuery using service account

## 5. Cloning the Repository

```bash
git clone https://github.com/nevinpolat/signALert.git
cd SignALert
```

---

## 6. Local Environment Setup (Python & UV)

```bash

uv sync
```

---

## 7. Environment Configuration

```bash
cp .env_template .env
```

### Edit `.env`

```bash
# GCP Project
GCP_PROJECT_ID=<your_project_id>

# Location
GCP_LOCATION=europe-west2

# BigQuery
GCP_BUCKET_NAME=<your_bucket_name>
GCP_DATASET=<your_bigquery_dataset>

# Credentials
GCP_KEY_PATH=service-account-google.json
GOOGLE_APPLICATION_CREDENTIALS=/app/google-credentials.json

# API Keys
ABUSEIP_API_KEY=<your_abuseipdb_api_key>
IPINFO_API_KEY=<your_ipinfo_api_key>
```

---

# ▶️ Running the Pipeline

## Step A: Launch Infrastructure

```bash
docker-compose up -d
docker ps
```

* Kestra → http://localhost:8080
* Streamlit Dashboard → (http://localhost:8501)

---

## Step B: Data Ingestion & Enrichment

1. Open Kestra UI
2. Import flows from `/kestra`
3. Execute:

**`ingest_and_enrich`**

### Pipeline Actions

* Load CSV → BigQuery
* Calculate risk scores
* Call APIs for enrichment
* Store enriched data

---

## Step C: dbt Cloud

1. Create a job


### Run Model

```bash
dbt run --select final_threat_intelligence
```

---

## Step D: Launch Dashboard


## 🐳 Docker (Recommended)
The dashboard should open automatically.  
If not, open:
http://localhost:8501


---

## 🧪 Local (uv)

```bash
uv sync
streamlit run app.py
```
or
```bash
uv run streamlit run App.py
```

---

# 📊 Streamlit Dashboard

---
# 📊 1. KPI PANEL (Top Metrics)
![alt text](image-1.png)

### Example Metrics

- Total Events: 10,000  
- Unique IPs: 10,000  
- Avg Risk Score: 2.65  
- RED Events: 155  

---

## 🧠 Metric Definitions

### Total Events
Total number of security events ingested from telemetry.  
Each row represents a single observed security or network event.

---

### Unique IPs
Number of distinct source IP addresses.

- If equal to total events → each event originates from a unique actor
- No repeated source persistence detected

---

### Average Risk Score (2.65)

The mean of DBT-calculated `final_risk_score`.

> Important: This is not a probability.

It is a weighted composite score derived from:

- Attack type scoring
- Geographic multipliers
- Asset criticality
- Behavioral indicators

---

### RED Events (155)

Count of high-severity events based on DBT rules:

> RED = `final_risk_score >= 85` or other high-risk conditions

These typically indicate:

- Active exploitation attempts
- Critical scanning behavior
- Confirmed malicious activity patterns

---

# 🚨 3. LIVE THREAT FEED 
![alt text](image-2.png)
### Example Record
226.172.240.219 → exploit-attempt → T1210 → RED → 90

---

## 🧠 Field Definitions

| Field             | Description                        |
|------------------|------------------------------------|
| ip               | Source IP address                 |
| attack_type      | DBT-classified behavior category  |
| mitre_technique  | MITRE ATT&CK mapping              |
| dst_port         | Targeted service port             |
| severity_icon    | Visual severity indicator         |
| final_risk_score | DBT computed risk score           |

---

## 🔴 Example: High Severity Event
226.172.240.219 → exploit-attempt → T1210 → RED → 90


**Interpretation:**

- High-confidence exploitation activity
- Mapped to MITRE technique T1210 (Exploitation of Remote Services)
- Indicates active attack behavior
- Classified as critical severity

---

## 🟢 Example: Benign Event
87.39.162.222 → benign → T1595 → GREEN → 0

**Interpretation:**

- Low-risk or passive activity
- No malicious indicators detected by DBT logic
- Logged for baseline visibility

---

## 🟡 Example: Medium Risk Event


104.232.31.117 → port-scan → T1046 → YELLOW → 60


**Interpretation:**

- Network reconnaissance detected
- Pre-exploitation behavior
- Possible staging activity

---

# 🧠 4. SOC CORRELATION VIEW (Attack → MITRE)

## 📌 Purpose

Maps behavioral classifications to MITRE ATT&CK techniques.


### Structure

![alt text](image-3.png)
Attack Type
↓
MITRE Technique


---

## 🧠 Example Mapping


exploit-attempt
└── T1210: Exploitation of Remote Services


---

## 🔥 SOC Value

This view helps identify:

- Dominant attack behaviors
- Frequently targeted MITRE techniques
- Overlap between behavioral categories and techniques

---

# 🔥 5. ATTACK TYPE ↔ MITRE CORRELATION MATRIX

## 📌 Description

A heatmap representing relationships between:

- Rows: attack_type  
- Columns: MITRE techniques  
- Values: event frequency  
![alt text](image-4.png)
---

## 🧠 Example Matrix

| Attack Type     | T1210 | T1046 |
|----------------|------|------|
| exploit-attempt | ████ |      |
| port-scan       |      | ████ |

---

## 🔥 Interpretation

### Strong one-to-one mapping
- Indicates clean classification logic

### Many-to-many mapping
- Suggests multi-stage attacks or noisy behavior patterns

---

## 🧠 SOC Insight

Helps evaluate:

- Classification accuracy
- Attack evolution patterns
- Detection rule overlap

---

# 📊 6. SEVERITY BREAKDOWN 


## Severity Levels

| Severity | Meaning                          |
|----------|----------------------------------|
| 🔴 RED   | Confirmed high-risk activity     |
| 🟠 ORANGE |High-suspicion / elevated risk   |
| 🟡 YELLOW| Suspicious or probing behavior   |
| 🟢 GREEN | Low-risk or benign activity      |

![alt text](image-5.png)
---

## 🧠 Interpretation

### High RED volume
- Active exploitation phase
- Ongoing attack activity

### High ORANGE volume
- Strong indicators of malicious intent
- Likely pre-exploitation or advanced staging activity
- Elevated anomaly signals requiring immediate review

### High YELLOW volume
- Reconnaissance phase
- Pre-attack scanning behavior

### High GREEN volume
- Background internet noise
- Non-malicious traffic

---

# 🧠 KEY TAKEAWAY

This dashboard does NOT:

- Infer attacker identity
- Simulate kill chains
- Assume persistence or attribution

It DOES:

- Present DBT-derived security truth
- Map behavior to MITRE ATT&CK
- Provide structured risk visualization
- the IP can be searched from the database :

![alt text](image-6.png)


---

# 🛠️ Troubleshooting

### Docker Permission Denied

```bash
sudo chmod 666 /var/run/docker.sock
```

---

### GCP Credentials Issues

* Ensure `.env` paths are correct
* Use absolute paths if needed
* Verify Docker volume mounting



---

# 🔮 Future Improvements

* ✅ Real-time streaming (Pub/Sub + Dataflow)
* ✅ Automated alerting (Slack / Email / SIEM)
* ✅ ML-based anomaly detection
* ✅ Threat actor attribution
* ✅ Historical trend analytics
* ✅ Multi-cloud support

---

# 📌 Summary

This pipeline provides:

* **Scalable threat ingestion**
* **Automated enrichment via APIs**
* **Structured intelligence via dbt**
* **Real-time SOC visibility**

All built with a **modern, modular, cloud-native stack**.

---

