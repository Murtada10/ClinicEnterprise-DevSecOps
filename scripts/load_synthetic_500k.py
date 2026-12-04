"""Load 500,000 synthetic patient rows into PostgreSQL 19 using COPY."""

import os
import random
import time
from datetime import date, timedelta

import psycopg
from dotenv import load_dotenv
from faker import Faker

TOTAL_ROWS = 500_000
BATCH_SIZE = 50_000
BLOOD_TYPES = ("A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-", "Unknown")
CONDITIONS = (
    "Routine annual checkup; no chronic conditions.",
    "Managed hypertension; regular cardiology follow-up.",
    "Type 2 diabetes; HbA1c monitored quarterly.",
    "Seasonal allergic rhinitis; antihistamine as needed.",
    "Mild asthma; rescue inhaler prescribed.",
    "Post-orthopedic physical therapy completed.",
    "Vitamin D deficiency; supplementation active.",
    "Hyperlipidemia; statin therapy and diet plan.",
)


def main() -> None:
    load_dotenv(".env")
    conninfo = (
        f"host={os.getenv('PGHOST', '127.0.0.1')} "
        f"port={os.getenv('PGPORT', '5432')} "
        f"dbname={os.getenv('PGDATABASE', 'clinicdb')} "
        f"user={os.getenv('PGUSER', 'clinic_app_user')} "
        f"password={(os.getenv('PGPASSWORD') or os.getenv('POSTGRES_APP_PASSWORD', ''))}"
    )

    fake = Faker()
    Faker.seed(42)
    rng = random.Random(42)

    print("Generating realistic Faker name pools...")
    first_names = [fake.first_name() for _ in range(2_000)]
    last_names = [fake.last_name() for _ in range(2_000)]
    base_dob = date(1945, 1, 1)

    start = time.perf_counter()
    with psycopg.connect(conninfo) as conn:
        with conn.cursor() as cur:
            copy_sql = (
                "COPY clinic.patients "
                "(first_name, last_name, date_of_birth, blood_type, "
                "medical_history_summary, phone_number, email, created_by) "
                "FROM STDIN"
            )
            with cur.copy(copy_sql) as copy:
                for i in range(1, TOTAL_ROWS + 1):
                    fname = rng.choice(first_names)
                    lname = rng.choice(last_names)
                    dob = base_dob + timedelta(days=rng.randint(0, 26_000))
                    blood = rng.choice(BLOOD_TYPES)
                    history = rng.choice(CONDITIONS)
                    phone = f"+48-600-{i:06d}"
                    email = f"patient.{i}@synthetic.clinic.local"
                    copy.write_row(
                        (fname, lname, dob, blood, history, phone, email, "faker_loader_500k")
                    )
                    if i % BATCH_SIZE == 0:
                        elapsed = time.perf_counter() - start
                        print(f"Loaded {i:,} / {TOTAL_ROWS:,} rows ({elapsed:.1f}s)")
        conn.commit()

    total_sec = time.perf_counter() - start
    print(f"Done! Loaded {TOTAL_ROWS:,} rows in {total_sec:.2f}s.")


if __name__ == "__main__":
    main()
