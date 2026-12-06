"""Consume GDPR-masked Debezium CDC events (JSON lines on stdin) into Bronze/Silver/Gold Parquet."""
from __future__ import annotations

import json
import sys
from pathlib import Path

import pandas as pd

OUT_ROOT = Path("data/lakehouse")


def main() -> None:
    records = []
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        msg = json.loads(line)
        payload = msg.get("payload", msg)
        if isinstance(payload, dict) and "event_id" in payload:
            records.append(payload)

    if not records:
        print("No CDC records received on stdin.")
        sys.exit(1)

    bronze_df = pd.DataFrame(records)
    for layer in ("bronze", "silver", "gold"):
        (OUT_ROOT / layer).mkdir(parents=True, exist_ok=True)

    bronze_path = OUT_ROOT / "bronze" / "clinical_events.parquet"
    bronze_df.to_parquet(bronze_path, index=False)

    # Silver: deduplicate by event_id (keep latest CDC event) & verify GDPR masking
    silver_df = bronze_df.drop_duplicates(subset=["event_id"], keep="last").copy()
    unmasked = silver_df[silver_df["patient_email"] != "***MASKED_GDPR***"]
    if len(unmasked) > 0:
        raise ValueError(f"GDPR check failed: {len(unmasked)} unmasked emails found!")
    silver_path = OUT_ROOT / "silver" / "clinical_events_dedup.parquet"
    silver_df.to_parquet(silver_path, index=False)

    # Gold: executive summary by lab_test & result_status
    gold_df = (
        silver_df.groupby(["lab_test", "result_status"], as_index=False)
        .size()
        .rename(columns={"size": "event_count"})
    )
    gold_path = OUT_ROOT / "gold" / "lab_status_summary.parquet"
    gold_df.to_parquet(gold_path, index=False)

    print(f"Bronze rows : {len(bronze_df):,} -> {bronze_path}")
    print(f"Silver rows : {len(silver_df):,} (deduped, 0 unmasked PII) -> {silver_path}")
    print(f"Gold table  :\n{gold_df.to_string(index=False)}")


if __name__ == "__main__":
    main()
