# ClinicEnterprise-DevSecOps

![ClinicEnterprise CI](https://github.com/Murtada10/ClinicEnterprise-DevSecOps/actions/workflows/ci.yml/badge.svg)

> **Project Status:** `Phase 1 Complete (v1.0.0) — Transitioning to Phase 2 (Linux & PostgreSQL HA)`  
> An end-to-end **Database Reliability Engineering (DBRE)** and **Secure Data Engineering Platform** blueprint, transitioning a Python extraction engine into a 7-tier, DevSecOps-hardened, and highly available data ecosystem.

---

## 1. Executive Overview
**ClinicEnterprise** is a personal enterprise-grade engineering platform demonstrating clean Object-Oriented architecture, defense-in-depth data security, and production database reliability across two structured phases:
- **Phase 1 (Completed — Nov 2026, Tagged `v1.0.0`):** 7-Tier Python 3.12 OOP Data Pipeline on an 11-table SQL Server database (benchmarked with **100,000+ patient records**), featuring Pydantic boundary validation, GDPR PII masking, Dependency Injection, parameterized repositories, structured logging, automated `pytest` (24 unit & API tests) & `Ruff` SAST CI gates, Parquet ingestion modules, and a hardened `FastAPI` DBRE control plane (`X-API-Key` auth, `chmod 600` secret isolation, and headless WSL2 Linux `cron` scheduling).
- **Phase 2 (Next — Dec 2026 – Jan 2027):** Migration to Linux-native **PostgreSQL 16/17 High Availability** (3-node Patroni cluster, HAProxy, PgBouncer), Point-in-Time Recovery (`pgBackRest` + MinIO S3), and full observability (`Prometheus`, `Grafana`, `Loki`).

> **Architecture & Security Documentation:** Full design and hardening references are available in [`docs/HLD.md`](docs/HLD.md), [`docs/FullApplicationFlow.md`](docs/FullApplicationFlow.md), and [`docs/SECURITY.md`](docs/SECURITY.md).

---

## 2. Target Architecture

```mermaid
flowchart TD
    subgraph App ["Phase 1: 7-Tier Python 3.12 Engine"]
        direction LR
        T1["Tier 1: Domain<br/>Pydantic & GDPR"]
        T2["Tier 2-3: Infra & Repo<br/>DI & Parameterized SQL"]
        T3["Tier 4-5: Services & QA<br/>Logging, Pytest & Ruff SAST"]
        T4["Tier 6-7: Lake & Control<br/>Parquet, X-API-Key & Cron"]
        T1 --> T2 --> T3 --> T4
    end

    subgraph DB ["Data & Reliability Layer"]
        direction LR
        SQL[("Phase 1: SQL Server<br/>11 Tables, 100K+ Patients & DMVs")]
        PG[("Phase 2: PostgreSQL HA<br/>Patroni + PgBouncer")]
    end

    subgraph Ops ["Observability & DR (Phase 2)"]
        direction LR
        MON["Prometheus & Grafana<br/>+ Loki Logs"]
        DR["pgBackRest PITR<br/>MinIO S3"]
    end

    T2 --> SQL
    SQL -.->|Phase 2 Migration| PG
    PG --> MON
    PG --> DR
```

---

## 3. Relational Schema & Performance Indexing (100K+ Dataset)
- **11-Table Normalized Schema (`database/sqlserver/01_schema.sql`):** Models end-to-end clinical, scheduling, pharmacy, and billing workflows across `Patients`, `Doctors`, `Departments`, `ClinicRooms`, `DoctorShifts`, `Appointments`, `MedicalRecords`, `Medications`, `Prescriptions`, `Invoices`, and `PaymentTransactions` (plus `__EFMigrationsHistory`), enforcing referential integrity (`PK`/`FK`) and standardized soft-delete & audit columns (`IsDeleted`, `CreateAt`, `CreateBy`, `ModifiedAt`, `ModifiedBy`).
- **100,000-Patient Scale & Filtered Indexing (`database/sqlserver/02_indexes.sql`):** Validated against a **100,000-row** `dbo.Patients` dataset. Right-sizes unbounded `nvarchar(max)` lookup fields (`PhoneNumber`, `Email`) and deploys active-record **Filtered Non-Clustered Indexes** (`WHERE IsDeleted = 0`) with covering `INCLUDE` columns (`IX_Patients_Active_Covering`, `IX_Patients_PhoneNumber_Active`, `IX_Patients_Email_Active`, plus active composite indexes on `Appointments` and `Invoices`) to eliminate full scans during API pagination and PII lookups.

---

## 4. Repository Structure

```text
ClinicEnterprise-DevSecOps/
├── .github/
│   └── workflows/
│       └── ci.yml                             # Automated GitHub Actions pytest & Ruff CI pipeline
├── api/
│   ├── main.py                                # FastAPI app, DI factory & DBRE/DE endpoints
│   └── security.py                            # X-API-Key auth using secrets.compare_digest()
├── database/
│   └── sqlserver/
│       ├── 01_schema.sql                      # 11-table relational DDL, PK/FK constraints & audit columns
│       └── 02_indexes.sql                     # Filtered Non-Clustered Indexes for 100K+ patient dataset
├── docs/
│   ├── HLD.md                                 # High-Level Design blueprint
│   ├── FullApplicationFlow.md                 # End-to-end execution flow documentation
│   └── SECURITY.md                            # DevSecOps, least-privilege DB & GDPR hardening controls
├── infrastructure/
│   └── database.py                            # SQL Server connection lifecycle via pyodbc & env config
├── ingestion/
│   ├── appointment_parquet_exporter.py        # Partitioned Parquet export & PII hashing
│   └── external_doctor_api_client.py          # Hardened external doctor API ingestion client
├── models/
│   ├── patient.py                             # Pydantic domain model & masked_phone() PII protection
│   ├── doctor.py                              # Doctor domain model & active-status validation
│   ├── appointment.py                         # Appointment domain model & object composition
│   └── invoice.py                             # Invoice domain model & boundary rules
├── repositories/
│   ├── patient_repository.py                  # Parameterized queries (?) & DI
│   ├──
