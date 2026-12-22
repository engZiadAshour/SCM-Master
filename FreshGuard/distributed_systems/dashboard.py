"""Streamlit dashboard for local MQTT inspection and alert history."""
from contextlib import closing
from pathlib import Path
import sqlite3

import pandas as pd
import streamlit as st

st.set_page_config(page_title="FreshGuard Dashboard", page_icon="🍊", layout="wide")

try:
    from streamlit_autorefresh import st_autorefresh
    st_autorefresh(interval=5000, key="freshguard_refresh")
except ImportError:
    st.info("Auto-refresh is unavailable. Install streamlit-autorefresh to enable it.")

BASE_DIR = Path(__file__).resolve().parent
DATABASE_PATH = Path(__import__("os").getenv("FRESHGUARD_DS_DB_PATH", str(BASE_DIR / "freshguard.db")))
STATUS_LABELS = {
    "ACCEPT_BIN": "Fresh / Accepted",
    "REVIEW_BIN": "Needs human review",
    "REJECT_BIN": "Spoiled / Rejected",
}

LEGACY_DECISION_MAP = {
    "ACCEPT - FRESH PRODUCT": "ACCEPT_BIN",
    "ACCEPT": "ACCEPT_BIN",
    "REJECT - SPOILED PRODUCT": "REJECT_BIN",
    "REJECT": "REJECT_BIN",
    "WARNING - NEEDS INSPECTION": "REVIEW_BIN",
    "REVIEW": "REVIEW_BIN",
}


def normalize_decision(value):
    text = str(value or "").strip().upper()
    if text in STATUS_LABELS:
        return text
    return LEGACY_DECISION_MAP.get(text)

st.title("🍊 FreshGuard")
st.subheader("Distributed inspection monitoring")
st.caption(f"Local MQTT database: {DATABASE_PATH}")

try:
    with closing(sqlite3.connect(DATABASE_PATH, timeout=5)) as conn:
        conn.row_factory = sqlite3.Row
        tables = {r["name"] for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table'")}
        if "inspections" not in tables:
            st.warning("Inspection database is not initialized. Start Database Service first.")
            st.stop()
        columns = {r["name"] for r in conn.execute("PRAGMA table_info(inspections)")}
        selected = [
            "id", "inspection_id", "product_id", "product_name",
            "freshness_score", "decision", "timestamp",
        ]
        selected += [c for c in ("confidence", "status", "defect_type", "needs_review", "model_version", "predicted_class") if c in columns]
        df = pd.read_sql_query(
            f"SELECT {', '.join(selected)} FROM inspections ORDER BY id DESC",
            conn,
        )
        alerts = pd.read_sql_query(
            "SELECT * FROM alerts ORDER BY id DESC LIMIT 100",
            conn,
        ) if "alerts" in tables else pd.DataFrame()
except (sqlite3.Error, pd.errors.DatabaseError) as error:
    st.error(f"Could not load local data: {error}")
    st.stop()

df["normalized_decision"] = df["decision"].map(normalize_decision)
total = len(df)
fresh = int((df["normalized_decision"] == "ACCEPT_BIN").sum()) if total else 0
review = int((df["normalized_decision"] == "REVIEW_BIN").sum()) if total else 0
spoiled = int((df["normalized_decision"] == "REJECT_BIN").sum()) if total else 0
waste_rate = spoiled / total if total else 0

c1, c2, c3, c4 = st.columns(4)
c1.metric("Total inspections", total)
c2.metric("Accepted", fresh)
c3.metric("Needs review", review)
c4.metric("Rejected", spoiled)

st.divider()
left, right = st.columns(2)
with left:
    st.subheader("Decision distribution")
    if total:
        chart = pd.DataFrame({
            "Decision": ["Accepted", "Review", "Rejected"],
            "Count": [fresh, review, spoiled],
        }).set_index("Decision")
        st.bar_chart(chart)
    else:
        st.info("No inspection messages received yet.")
with right:
    st.subheader("Rejected product rate")
    st.metric("Rejected / all inspections", f"{waste_rate:.1%}")
    st.progress(waste_rate)

st.divider()
st.subheader("Recent inspections")
if total:
    filter_options = ["All", *STATUS_LABELS.keys()]
    status_filter = st.selectbox(
        "Decision filter",
        filter_options,
        format_func=lambda x: "All" if x == "All" else STATUS_LABELS[x],
    )
    search_text = st.text_input("Search product or inspection ID")
    filtered = df.copy()
    if status_filter != "All":
        filtered = filtered[filtered["normalized_decision"] == status_filter]
    if search_text:
        mask = (
            filtered["product_name"].astype("string").str.contains(search_text, case=False, na=False, regex=False)
            | filtered["inspection_id"].astype("string").str.contains(search_text, case=False, na=False, regex=False)
        )
        filtered = filtered[mask]
    shown = filtered.copy()
    shown["decision"] = shown["normalized_decision"].map(STATUS_LABELS).fillna(shown["decision"])
    shown = shown.drop(columns=["normalized_decision"])
    st.dataframe(shown, use_container_width=True, hide_index=True)
    st.download_button(
        "Download inspection CSV",
        data=filtered.to_csv(index=False).encode("utf-8-sig"),
        file_name="FreshGuard_Inspections.csv",
        mime="text/csv",
    )
else:
    st.info("No inspection records yet. Start Mosquitto, Decision Engine and Database Service.")

st.divider()
st.subheader("Recent quality alerts")
if not alerts.empty:
    st.dataframe(alerts, use_container_width=True, hide_index=True)
    st.download_button(
        "Download alerts CSV",
        data=alerts.to_csv(index=False).encode("utf-8-sig"),
        file_name="FreshGuard_Alerts.csv",
        mime="text/csv",
    )
else:
    st.info("No local MQTT alerts have been recorded yet.")

st.divider()
st.subheader("Recorded logical sorting history")
sorting_csv = BASE_DIR / "sorting_records.csv"
if sorting_csv.is_file():
    try:
        sorting_df = pd.read_csv(sorting_csv)
        if not sorting_df.empty:
            st.dataframe(sorting_df, use_container_width=True, hide_index=True)
            st.caption(f"Source: {sorting_csv}")
            st.download_button(
                "Download sorting history CSV",
                data=sorting_df.to_csv(index=False).encode("utf-8-sig"),
                file_name="FreshGuard_Sorting_History.csv",
                mime="text/csv",
            )
        else:
            st.info("No sorting records have been recorded yet.")
    except (OSError, pd.errors.ParserError) as error:
        st.error(f"Could not load sorting history: {error}")
else:
    st.info("Sorting history CSV is not present.")

st.caption("FreshGuard | MQTT decision and alert monitoring")
