# ClinicEnterprise-DevSecOps

[https://github.com/Murtada10/ClinicEnterprise-DevSecOps/actions/workflows/ci.yml/badge.svg]

> **Project Status:** `Phase 1 (v1.0.0) & Phase 2 (v2.0.0) Complete — Production PostgreSQL 19 HA, S3 PITR & Observability`  
> An end-to-end **Database Reliability Engineering (DBRE)** and **Secure Data Engineering Platform**, combining a 7-tier Python/FastAPI control plane with a 10-container, DevSecOps-hardened **PostgreSQL 19 High-Availability** ecosystem verified across **13 SRE debugging drills**.

---

## 1. Executive Overview
**ClinicEnterprise** demonstrates clean Object-Oriented architecture, defense-in-depth data security, and production database reliability across two completed phases:
- **Phase 1 (Completed — Nov 2026, Tagged `v1.0.0`):** 7-Tier Python OOP Data Pipeline on an 11-table SQL Server database (benchmarked with **100,000+ patient records**), featuring Pydantic boundary validation, GDPR PII masking, Dependency Injection, parameterized repositories, structured logging, automated `pytest` (24 unit & API tests) & `Ruff` SAST CI gates, Parquet ingestion modules, and a hardened `FastAPI` DBRE control plane (`X-API-Key` auth via `secrets.compare_digest()`, `chmod 600` secret isolation, and headless Linux `cron` scheduling).
- **Phase 2 (Completed — Dec 2026, Tagged `v2.0.0`):** Full migration to native Linux Docker Engine CE & **PostgreSQL 19.0 High Availability** — dual-backend `psycopg3` repositories, global FastAPI `503` outage handler, **500,001-row** benchmark dataset, **3-node Patroni 4.1.5 + `etcd` + HAProxy 3.0** cluster, **PgBouncer** transaction pooling, **pgBackRest 2.60.1 + RustFS (S3)** Point-in-Time Recovery, and **Prometheus + `postgres_exporter` + Grafana v13.3.2** observability.

> **Architecture, Security & SRE Postmortems:** Full references live in [`docs/HLD.md`](docs/HLD.md), [`docs/FullApplicationFlow.md`](docs/FullApplicationFlow.md), [`docs/SECURITY.md`](docs/SECURITY.md), and [`docs/PHASE2_DEBUG_LOG.md`](docs/PHASE2_DEBUG_LOG.md).

---

## 2. Production HA Architecture (`v2.0.0`)

```mermaid
flowchart TD
    subgraph App ["7-Tier Python & FastAPI Control Plane"]
        direction LR
        T1["Tier 1: Domain<br/>Pydantic & GDPR Masking"]
        T2["Tier 2-3: Dual-Backend Repo<br/>psycopg3 + pyodbc (DI)"]
        T3["Tier 4-5: Services & QA<br/>503 Handler, Pytest & Ruff"]
        T4["Tier 6-7: Lake & API<br/>Parquet Export & X-API-Key"]
        T1 --> T2 --> T3 --> T4
    end

    subgraph Routing ["HA Routing & Connection Pooling"]
        PGB["PgBouncer :6432<br/>Transaction Mode (500 -> 20)"]
        HAP["HAProxy 3.0<br/>:5000 RW | :5001 RO | :7000 Stats"]
        PGB --> HAP
    end

    subgraph DB ["3-Node Patroni 4.1.5 + PostgreSQL 19.0 Cluster"]
        direction LR
        N1[("patroni1<br/>PG 19 + pgBackRest")]
        N2[("patroni2<br/>PG 19 + pgBackRest")]
        N3[("patroni3<br/>PG 19 + pgBackRest")]
        ETCD["etcd DCS<br/>Quorum & Split-Brain Guard"]
        N1 <--> ETCD
        N2 <--> ETCD
        N3 <--> ETCD
    end

    subgraph Ops ["Backup, PITR & Observability"]
        direction LR
        S3["RustFS S3 :9000<br/>pgBackRest 2.60.1 WAL + Full"]
        MON["postgres_exporter -> Prometheus :9090<br/>-> Grafana v13.3.2 :3000"]
    end

    T2 --> PGB
    HAP --> N1
    HAP --> N2
    HAP --> N3
    N1 --> S3
    HAP --> MON
```

---

## 3. Verified `v2.0.0` Production & SRE Benchmarks (`13 / 13` Drills Passed)

| SRE Drill / Capability | Verified Production Result |
| :--- | :--- |
| **Bulk Ingestion (`psycopg3` `COPY`)** | Loaded **500,000 synthetic patients** in **`5.21s`** (~96,000 rows/sec, 500,001 total rows) |
| **Covering Index vs. Seq Scan** | **`0.30 ms`** (`idx_patients_phone_active`) vs. **`153.26 ms`** `Parallel Seq Scan` (auto-captured by `auto_explain`) |
| **PG 19 Online `REPACK (CONCURRENTLY)`** | After 250K bulk `UPDATE` bloat (`421 MB`), reclaimed **185 MB (44%)** online in **`0.40s`** (`421 MB -> 236 MB`) |
| **Sudden Leader Crash Failover** | Hard `SIGKILL` on Leader -> automatic failover in **`33.39s` RTO**, **`RPO = 0`**, automatic `TL=2` rejoin |
| **Split-Brain Prevention (`etcd` Pause)** | Leader self-demoted to read-only (`cannot execute INSERT in a read-only transaction`), auto-healed to `TL=3` |
| **PgBouncer Connection Storm** | **150/150** concurrent clients completed in **`1.80s`** (`0` errors, **`23`** PG backends vs. `max_connections=100`) |
| **S3 Point-in-Time Recovery (PITR)** | Isolated sandbox restore from `RustFS` S3 recovered dropped `pitr_clinical_orders` to exact microsecond UTC target |
| **Full 10-Container HA Footprint** | Complete HA + S3 + Monitoring stack verified at **~508 MiB RAM total** (non-root `uid=999(postgres)`) |

---

## 4. Repository Structure

```text
ClinicEnterprise-DevSecOps/
├── .github/workflows/ci.yml                   # Automated GitHub Actions pytest & Ruff SAST CI pipeline
├── api/
│   ├── main.py                                # FastAPI control plane, DI factory & global 503 DB handler
│   └── security.py                            # X-API-Key auth using secrets.compare_digest()
├── database/
│   ├── postgres/                              # PG 19 least-privilege roles, 11-table DDL & 21 indexes
│   └── sqlserver/                             # Phase 1 SQL Server DDL & Filtered Non-Clustered Indexes
├── docker/
│   ├── patroni/                               # Non-root PG 19 + Patroni 4.1.5 + pgBackRest 2.60.1 image & configs
│   └── monitoring/                            # Prometheus scrape config & Grafana auto-provisioned datasource
├── docs/
│   ├── HLD.md                                 # High-Level Design blueprint
│   ├── FullApplicationFlow.md                 # End-to-end execution flow documentation
│   ├── SECURITY.md                            # DevSecOps, least-privilege DB & GDPR hardening controls
│   └── PHASE2_DEBUG_LOG.md                    # Complete SRE Root Cause Analysis log (Drills #1-#12)
├── infrastructure/
│   ├── database.py                            # Phase 1 SQL Server connection lifecycle (pyodbc)
│   └── postgres_database.py                   # Phase 2 PostgreSQL 19 connection pooling (psycopg3)
├── ingestion/
│   ├── appointment_parquet_exporter.py        # Partitioned Parquet export & PII phone hashing
│   └── external_doctor_api_client.py          # Hardened external doctor API ingestion client
├── models/                                    # Pydantic domain models & GDPR masked_phone()
├── repositories/
│   ├── postgres/                              # PostgreSQL 19 parameterized repositories
│   └── ...                                    # SQL Server repositories & DMV health telemetry
├── scripts/
│   └── load_synthetic_500k.py                 # 500,000-row Faker + psycopg3 COPY benchmark loader
├── services/clinic_service.py                 # Business rules, DI coordination & GDPR-safe logging
├── tests/                                     # 24 passing unit, API, PII-leak & Parquet tests
├── docker-compose.yml                         # Single-node PostgreSQL 19 local dev container
├── docker-compose.ha.yml                      # Full 10-container HA + PgBouncer + S3 + Monitoring stack
├── .env.example                               # Safe placeholder environment template (zero secrets)
└── README.md
```

---

## 5. Implementation Roadmap & Progress

### Phase 1: 7-Tier Core Python Pipeline (`v1.0.0` — Complete)
- [x] **11-Table Schema & 100K+ Indexing:** SQL Server DDL (`01_schema.sql`) and Filtered Covering Indexes (`02_indexes.sql`).
- [x] **Tiers 1–4 (OOP, DI & GDPR Security):** Pydantic models, `masked_phone()`, parameterized SQL, and zero-PII-leak logging.
- [x] **Tiers 5–7 (CI, Parquet & FastAPI Control Plane):** 24 `pytest` tests, `Ruff` SAST in GitHub Actions, Parquet exports, `X-API-Key` auth, and Linux `cron`.

### Phase 2: Linux & PostgreSQL 19 HA Platform (`v2.0.0` — Complete)
- [x] **Native Linux & Docker CE Migration:** Native WSL2 Ubuntu (`~/projects/`), LF line endings, `127.0.0.1` binding, non-root `uid=999(postgres)`, zero secrets in Git.
- [x] **Dual-Backend `psycopg3` + 500K Observability:** PostgreSQL 19.0 schema/indexes, global `503` handler, `pg_stat_statements`, `auto_explain`, lock triage, and PG 19 online `REPACK (CONCURRENTLY)`.
- [x] **3-Node Patroni HA + HAProxy + PgBouncer:** Automated failover (`33.39s` RTO / `RPO = 0`), `pg_rewind` rejoin, `etcd` split-brain demotion, and 150-client storm multiplexing.
- [x] **S3 Disaster Recovery & Monitoring:** `pgBackRest 2.60.1` + `RustFS` S3 continuous WAL archiving, verified isolated PITR, and Prometheus + `postgres_exporter` + Grafana `v13.3.2`.

### Phase 3: Cloud Infrastructure & Streaming Data (Next)
- [ ] **IaC & Orchestration:** Terraform + Kubernetes (CloudNativePG / Helm) deployment.
- [ ] **Real-Time CDC & Lakehouse:** Debezium/Kafka CDC streaming into Databricks / Parquet analytics.

---

## 6. Quick Start

```bash
# 1. Configure local environment variables (never commit .env)
cp .env.example .env

# 2. Install Python dependencies & run QA gates
pip install -r requirements.txt
ruff check .
pytest -v

# 3A. Launch single-node PostgreSQL 19 dev instance (127.0.0.1:5432)
docker compose up -d

# 3B. OR build & launch the full 10-container HA + S3 + Monitoring stack
docker build -t clinic-patroni-pg19:latest docker/patroni
docker compose -f docker-compose.ha.yml up -d
# Primary RW: 127.0.0.1:6432 (PgBouncer) / 5000 (HAProxy) | Replicas RO: 5001
# HAProxy Stats: http://127.0.0.1:7000 | Prometheus: http://127.0.0.1:9090 | Grafana: http://127.0.0.1:3000

# 4. Launch the hardened FastAPI control plane
uvicorn api.main:app --host 127.0.0.1 --port 8000
```
