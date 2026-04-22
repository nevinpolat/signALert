import os
import streamlit as st
import plotly.express as px
from google.cloud import bigquery

# -----------------------------
# CONFIG
# -----------------------------
st.set_page_config(
    page_title="SOC Command Center",
    layout="wide",
    page_icon="🛡️"
)

st.title("🛡️ SignALert SOC Intelligence Console")
st.caption("All metrics derived directly from DBT BigQuery model")

# -----------------------------
# ENV
# -----------------------------
PROJECT_ID = os.getenv("GCP_PROJECT_ID")
DATASET = os.getenv("GCP_DATASET")

if not PROJECT_ID or not DATASET:
    st.error("Missing GCP_PROJECT_ID or GCP_DATASET")
    st.stop()

TABLE = f"`{PROJECT_ID}.{DATASET}.final_threat_intelligence`"

client = bigquery.Client(project=PROJECT_ID)

# -----------------------------
# KPI
# -----------------------------
@st.cache_data(ttl=30)
def kpis():
    q = f"""
    SELECT
      COUNT(*) AS total_events,
      COUNT(DISTINCT ip) AS unique_ips,
      AVG(final_risk_score) AS avg_risk,
      COUNTIF(severity_level = 'RED') AS red_events,
      COUNTIF(severity_level = 'YELLOW') AS yellow_events,
      COUNTIF(severity_level = 'GREEN') AS green_events
    FROM {TABLE}
    """
    return client.query(q).to_dataframe().iloc[0]

# -----------------------------
# LIVE FEED
# -----------------------------
@st.cache_data(ttl=10)
def feed():
    q = f"""
    SELECT *
    FROM {TABLE}
    ORDER BY timestamp DESC
    LIMIT 200
    """
    return client.query(q).to_dataframe()

# -----------------------------
# MITRE vs ATTACK TYPE
# -----------------------------
@st.cache_data(ttl=60)
def mitre_attack():
    q = f"""
    SELECT
      attack_type,
      mitre_technique,
      COUNT(*) AS events,
      AVG(final_risk_score) AS avg_risk
    FROM {TABLE}
    GROUP BY attack_type, mitre_technique
    ORDER BY events DESC
    """
    return client.query(q).to_dataframe()

# -----------------------------
# SEVERITY DISTRIBUTION
# -----------------------------
@st.cache_data(ttl=60)
def severity():
    q = f"""
    SELECT
      severity_level,
      COUNT(*) AS events,
      AVG(final_risk_score) AS avg_risk
    FROM {TABLE}
    GROUP BY severity_level
    """
    return client.query(q).to_dataframe()

# -----------------------------
# KPI RIBBON
# -----------------------------
k = kpis()

c1, c2, c3, c4 = st.columns(4)
c1.metric("Total Events", int(k.total_events))
c2.metric("Unique IPs", int(k.unique_ips))
c3.metric("Avg Risk Score", round(k.avg_risk, 2))
c4.metric("RED Events", int(k.red_events))

# -----------------------------
# 🚨 LIVE FEED (DBT TRUTH)
# -----------------------------
df = feed()

st.subheader("🚨 Live Threat Feed ")

df["severity_icon"] = df["severity_level"].map({
    "RED": "🔴 RED",
    "YELLOW": "🟡 YELLOW",
    "GREEN": "🟢 GREEN"
})

st.dataframe(
    df[
        [
            "timestamp",
            "ip",
            "country",
            "attack_type",
            "mitre_technique",
            "dst_port",
            "severity_icon",
            "final_risk_score"
        ]
    ],
    use_container_width=True,
    height=420
)

st.subheader("🧠 SOC Correlation View (Attack → MITRE)")

m = mitre_attack()

# aggregate for hierarchy
hier_df = m.groupby(["attack_type", "mitre_technique"], as_index=False)["events"].sum()

fig = px.sunburst(
    hier_df,
    path=["attack_type", "mitre_technique"],
    values="events",
    color="events",
    color_continuous_scale="Reds",
)

fig.update_layout(
    margin=dict(t=10, l=10, r=10, b=10)
)

st.plotly_chart(fig, use_container_width=True)

st.subheader("🔥 Attack Type ↔ MITRE Technique Correlation Matrix")

m = mitre_attack()

heat = m.pivot_table(
    index="attack_type",
    columns="mitre_technique",
    values="events",
    fill_value=0
)

fig = px.imshow(
    heat,
    text_auto=True,
    color_continuous_scale="Reds",
    aspect="auto"
)

fig.update_layout(
    xaxis_title="MITRE Technique",
    yaxis_title="Attack Type"
)

st.plotly_chart(fig, use_container_width=True)
# -----------------------------
# 📊 SEVERITY BREAKDOWN 
# -----------------------------
st.subheader("📊 Severity Breakdown ")

s = severity()

color_map = {
    "RED": "#ff4b4b",
    "YELLOW": "#ffd700",
    "GREEN": "#2ecc71"
}

fig2 = px.bar(
    s,
    x="severity_level",
    y="events",
    color="severity_level",
    color_discrete_map=color_map
)

st.plotly_chart(fig2, use_container_width=True)

# -----------------------------
# 🔍 INVESTIGATION PANEL
# -----------------------------
st.subheader("🔍 IP Investigation")

ip = st.text_input("Enter IP")

if ip:
    q = f"""
    SELECT *
    FROM {TABLE}
    WHERE ip = '{ip}'
    ORDER BY timestamp DESC
    """
    res = client.query(q).to_dataframe()
    st.dataframe(res, use_container_width=True)

# -----------------------------
# FOOTER
# -----------------------------
st.caption("DBT SOC Dashboard | Truth-driven risk intelligence | No post-processing")