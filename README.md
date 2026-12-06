# ClinicEnterprise-DevSecOps

[CI](https://www.google.com/search?q=https%3A%2F%2Fgithub.com%2FMurtada10%2FClinicEnterprise-DevSecOps%2Factions%2Fworkflows%2Fci.yml)

> **Project Status:** `Phase 1 (v1.0.0), Phase 2 (v2.0.0) & Phase 3 (v3.0.0) — 100% Complete`  
> An end-to-end **Database Reliability Engineering (DBRE)** and **Cloud-Native Data Platform**, combining a 7-tier Python/FastAPI control plane, **PostgreSQL 19.0 High Availability** across **Kubernetes (CloudNativePG)** and **Docker (Patroni)**, **Terraform IaC**, **Barman Cloud S3 PITR**, real-time **Debezium 3.0 + Redpanda CDC**, **Prometheus/Alertmanager**, and **PostgreSQL 19 RLS** multi-tenancy—verified across **19 SRE debugging drills**.

---

## 1. Executive Overview
**ClinicEnterprise** demonstrates clean Object-Oriented architecture, defense-in-depth data security, and production database reliability across three completed phases:
- **Phase 1 (Completed — Nov 2026, Tagged `v1.0.0`):** 7-Tier Python OOP Data Pipeline on an 11-table SQL Server database (benchmarked with **100,000+ patient records**), featuring Pydantic boundary validation, GDPR PII masking, Dependency Injection, parameterized repositories, structured logging, automated `pytest` (24 unit & API tests) & `Ruff` SAST CI gates, Parquet exports, and a hardened `FastAPI` DBRE control plane (`X-API-Key` auth via `secrets.compare_digest()`, `chmod 600` secret isolation, and headless Linux `cron`).
- **Phase 2 (Completed — Dec 2026, Tagged `v2.0.0`):** Full migration to native Linux Docker Engine CE & **PostgreSQL 19.0 High Availability** — dual-backend `psycopg3` repositories, global FastAPI `503` outage handler, **500,001-row** benchmark dataset, **3-node Patroni 4.1.5 + `etcd` + HAProxy 3.0** cluster, **PgBouncer** transaction pooling, **pgBackRest 2.60.1 + RustFS (S3)** Point-in-Time Recovery, and **Prometheus + `postgres_exporter` + Grafana v13.3.2** observability.
- **Phase 3 (Completed — Dec 2026, Tagged `v3.0.0`):** Cloud-native evolution on a 4-node **Kubernetes (`k3d` v1.35.5)** cluster provisioned via modular **Terraform IaC (`v1.17.3`)** with Zero-Trust `NetworkPolicy` firewalls, **CloudNativePG (`v1.30.2`)** 3-node PostgreSQL 19.0 HA + 2-instance TLS PgBouncer pooler, **Barman Cloud CNPG-I (`v0.16.0`) + `cert-manager`** S3 PITR, **Debezium 3.0 + Redpanda** real-time `pgoutput` CDC with live GDPR PII masking (`***MASKED_GDPR***`) into a **Bronze/Silver/Gold Parquet** Medallion lakehouse, K8s **Prometheus + Alertmanager**, autoscaling **FastAPI HPA**, fail-closed **PostgreSQL 19 Row-Level Security (RLS)** multi-tenancy, an automated **Index/Bloat/Slot Advisor**, and a **Zero-Downtime SQL Migration CI Gate**.

> **Operations, Architecture & SRE Postmortems:** Full references live in [`RUNBOOK.md`](RUNBOOK.md), [docs/HLD.md](https://www.google.com/search?q=docs%2FHLD.md), [docs/FullApplicationFlow.md](https://www.google.com/search?q=docs%2FFullApplicationFlow.md), [docs/SECURITY.md](https://www.google.com/search?q=docs%2FSECURITY.md), [docs/PHASE2\_DEBUG\_LOG.md](https://www.google.com/search?q=docs%2FPHASE2_DEBUG_LOG.md), and [docs/PHASE3\_DEBUG\_LOG.md](https://www.google.com/search?q=docs%2FPHASE3_DEBUG_LOG.md).

---

## 2. Cloud-Native Kubernetes & CDC Architecture (`v3.0.0`)

```mermaid
flowchart TD
    subgraph IaC ["Terraform IaC (v1.17.3) & Zero-Trust Security"]
        TF["Modular Terraform (kubernetes + helm)<br/>4 Namespaces, Least-Privilege ServiceAccounts,<br/>Default-Deny NetworkPolicy & K8s Secrets"]
    end

    subgraph AppTier ["clinic-app Namespace — Autoscaling API"]
        API["FastAPI Control Plane (Non-Root)<br/>HorizontalPodAutoscaler (2-5 Pods, 50% CPU)"]
    end

    subgraph K8sDB ["clinic-db Namespace — CloudNativePG v1.30.2 (PG 19.0 HA)"]
        PGB["HA PgBouncer Pooler (2 Replicas)<br/>TLS sslmode=require (:5432)"]
        PG1[("clinic-pg-1<br/>Primary / Standby")]
        PG2[("clinic-pg-2<br/>Primary / Standby")]
        PG3[("clinic-pg-3<br/>Standby (Anti-Affinity)")]
        S3K8S["RustFS S3 ObjectStore (:9000)<br/>Barman Cloud CNPG-I + cert-manager PITR"]
        RLS["PG 19 Row-Level Security (RLS)<br/>Fail-Closed Multi-Tenant Guard"]
        PGB --> PG1
        PG1 <--> PG2
        PG1 <--> PG3
        PG1 --- RLS
        PG1 --> S3K8S
    end

    subgraph CDC ["clinic-cdc Namespace — Real-Time Streaming & Lakehouse"]
        DEB["Debezium 3.0 Connect<br/>TLS pgoutput + MaskField GDPR SMT"]
        RP["Redpanda v24.3.1<br/>Kafka-Compatible Broker"]
        MED["Python Medallion Sink<br/>Bronze -> Silver (Deduped) -> Gold Parquet"]
        DEB --> RP --> MED
    end

    subgraph Obs ["clinic-obs & CI/CD Automation"]
        PROM["Prometheus + Alertmanager<br/>Scrapes clinic-pg-metrics:9187 (3 DBRE Alerts)"]
        ADV["PG 19 Index/Bloat/Slot Advisor<br/>scripts/pg_advisor.sql + Migration CI Gate"]
    end

    TF --> K8sDB
    TF --> CDC
    API --> PGB
    PG1 -->|"WAL Logical Slot (clinic_cdc_slot)"| DEB
    PG1 --> PROM
    PG1 --> ADV
```

### Phase 2 Docker HA Architecture (`v2.0.0` — Patroni + etcd + HAProxy + pgBackRest S3)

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

## 3. Verified Production & SRE Benchmarks (`19` Drills Passed)

### Phase 3 — Cloud-Native Kubernetes, Terraform, S3 PITR, CDC & RLS (`v3.0.0`)

| SRE Drill / Capability | Verified Production Result |
| :--- | :--- |
| **Drill `#13`: Terraform Drift & Full Rebuild** | Deleted `default-deny-ingress` firewall -> caught via `terraform plan`; full `destroy` + `apply` rebuilt **10 K8s resources in `6.62s`** with **`0` drift** |
| **Drill `#14`: K8s Primary Pod Hard Kill** | Force-killed primary `clinic-pg-2` (`--grace-period=0`) -> CloudNativePG promoted `clinic-pg-1` in **`21s` RTO**, **`RPO = 0`** over TLS PgBouncer; old pod self-healed in **`12s`** |
| **Drill `#15`: K8s S3 Barman Cloud PITR** | `cert-manager v1.20.0` + Barman Cloud CNPG-I `v0.16.0` + RustFS S3 `ObjectStore`; isolated `clinic-pg-pitr-restore` Cluster recovered dropped `k8s_pitr_canary` (`WAW-PITR-001`) to exact post-commit UTC timestamp |
| **Drill `#16`: Debezium WAL Slot Bloat & Recovery** | Paused connector during **10,000-row burst** -> **`18 MB`** retained WAL lag -> resumed -> drained to **`0` bytes in `<8s`**; Medallion sink produced **`10,003` Bronze -> `10,002` Silver** (`0` unmasked PII) |
| **Drill `#17`: Zero-Downtime K8s Rolling Update** | Rolled `shared_buffers=160MB` & `work_mem=16MB` (`primaryUpdateStrategy: unsupervised`) across 3 pods in **`47s`** (`clinic-pg-1 -> clinic-pg-2`, **`0`** PgBouncer restarts); Prometheus `cnpg_collector_up=1` + 3 Alertmanager rules + 2-replica FastAPI HPA (`200 OK`) |
| **Drill `#18`: PG 19 RLS Multi-Tenancy Pen-Test** | Verified fail-closed (`0` rows with no tenant), strict `clinic_warsaw` vs `clinic_riyadh` scoping, and **`DELETE 0`** on cross-tenant attack as `clinic_app` |
| **Automated Advisor & Migration CI Gate** | Live `pg_advisor.sql` checks MVCC bloat, sequential scans & WAL slot lag; `check_migration_safety.py` blocks unguarded DDL in GitHub Actions CI |

### Phase 2 — Docker HA, Scale, Pooling & S3 PITR (`v2.0.0`)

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
├── .github/workflows/ci.yml                   # GitHub Actions: Ruff SAST, pytest & Zero-Downtime SQL CI Gate
├── RUNBOOK.md                                 # Production DBRE incident response & K8s/CDC runbook
├── api/
│   ├── main.py                                # FastAPI control plane, DI factory & global 503 DB handler
│   └── security.py                            # X-API-Key auth using secrets.compare_digest()
├── database/
│   ├── postgres/                              # PG 19 roles, 11-table DDL, 21 indexes & 03_rls_multitenancy.sql
│   └── sqlserver/                             # Phase 1 SQL Server DDL & Filtered Non-Clustered Indexes
├── docker/
│   ├── api/Dockerfile                         # Non-root Python 3.12 FastAPI container for K8s HPA
│   ├── patroni/                               # Non-root PG 19 + Patroni 4.1.5 + pgBackRest 2.60.1 image & configs
│   └── monitoring/                            # Prometheus scrape config & Grafana auto-provisioned datasource
├── docs/
│   ├── HLD.md                                 # High-Level Design blueprint
│   ├── FullApplicationFlow.md                 # End-to-end execution flow documentation
│   ├── SECURITY.md                            # DevSecOps, least-privilege DB & GDPR hardening controls
│   ├── PHASE2_DEBUG_LOG.md                    # Phase 2 SRE Root Cause Analysis log (Drills #1-#12)
│   └── PHASE3_DEBUG_LOG.md                    # Phase 3 K8s, Terraform, S3 PITR, CDC & RLS log (Drills #13-#18)
├── infra/
│   ├── k3d-cluster.yaml                       # 4-node k3d Kubernetes v1.35.5 cluster config (1 CP + 3 workers)
│   ├── terraform/                             # Modular Terraform IaC (namespaces, RBAC, NetworkPolicy, Secrets, CNPG Helm)
│   └── k8s/                                   # CNPG Cluster, TLS PgBouncer, Barman S3 ObjectStore, PITR, CDC, Prometheus & FastAPI HPA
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
│   ├── load_synthetic_500k.py                 # 500,000-row Faker + psycopg3 COPY benchmark loader
│   ├── cdc_medallion_sink.py                  # Debezium CDC -> Bronze / Silver / Gold Parquet lakehouse sink
│   ├── pg_advisor.sql                         # Automated PG 19 MVCC bloat, index & WAL slot advisor
│   └── check_migration_safety.py              # Zero-downtime SQL DDL lock-safety CI gate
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

### Phase 3: Cloud-Native Kubernetes, Terraform & Streaming CDC (`v3.0.0` — 100% Complete)
- [x] **Kubernetes & Terraform IaC:** 4-node `k3d` K8s `v1.35.5` cluster, modular Terraform (`6.62s` rebuild, `0` drift), least-privilege `ServiceAccount`s, and Zero-Trust `NetworkPolicy`.
- [x] **CloudNativePG Operator, PG 19.0 HA & S3 PITR:** 3-node `Cluster` CRD with pod anti-affinity, 2-instance TLS PgBouncer `Pooler`, `21s` RTO / `RPO = 0` failover, `cert-manager` + Barman Cloud CNPG-I S3 PITR (Drill `#15`), and `47s` zero-downtime rolling update (Drill `#17`).
- [x] **Real-Time Debezium 3.0 + Redpanda CDC:** TLS `pgoutput` WAL streaming, live GDPR PII masking SMT (`***MASKED_GDPR***`), 10K-row WAL lag recovery drill (`#16`), and Bronze/Silver/Gold Parquet sink.
- [x] **Observability, Autoscaling & Multi-Tenant Security:** K8s Prometheus + Alertmanager (`clinic-pg-metrics:9187`, 3 DBRE alert rules), non-root FastAPI `HorizontalPodAutoscaler` (`2–5` pods), PostgreSQL 19 RLS multi-tenancy (`DELETE 0` cross-tenant block, Drill `#18`), automated `pg_advisor.sql`, Zero-Downtime SQL Migration CI gate, and `RUNBOOK.md`.

---

## 6. Quick Start

```bash
# 1. Configure local environment variables (never commit .env)
cp .env.example .env

# 2. Install Python dependencies & run QA / Migration safety gates
pip install -r requirements.txt
ruff check .
pytest -v
python3 scripts/check_migration_safety.py

# 3A. Launch single-node PostgreSQL 19 dev instance (127.0.0.1:5432)
docker compose up -d

# 3B. OR build & launch the Phase 2 10-container HA + S3 + Monitoring stack
docker build -t clinic-patroni-pg19:latest docker/patroni
docker compose -f docker-compose.ha.yml up -d
# Primary RW: 127.0.0.1:6432 (PgBouncer) / 5000 (HAProxy) | Replicas RO: 5001
# HAProxy Stats: http://127.0.0.1:7000 | Prometheus: http://127.0.0.1:9090 | Grafana: http://127.0.0.1:3000

# 3C. OR provision the Phase 3 Cloud-Native Kubernetes + Terraform + CloudNativePG stack
k3d cluster create --config infra/k3d-cluster.yaml
cd infra/terraform && cp terraform.tfvars.example terraform.tfvars && terraform init && terraform apply
kubectl apply -f infra/k8s/postgres-cluster.yaml -f infra/k8s/postgres-pooler.yaml -f infra/k8s/s3-objectstore.yaml -f infra/k8s/cdc-stack.yaml -f infra/k8s/observability-stack.yaml -f infra/k8s/fastapi-hpa.yaml

# 4. Launch the hardened FastAPI control plane locally
uvicorn api.main:app --host 127.0.0.1 --port 8000
```
