# ClinicEnterprise-DevSecOps

[[https://github.com/Murtada10/ClinicEnterprise-DevSecOps/actions/workflows/ci.yml/badge.svg]](https://github.com/Murtada10/ClinicEnterprise-DevSecOps/actions/workflows/ci.yml)

> **Project Status:** `Phase 1 (v1.0.0) & Phase 2 (v2.0.0) Complete | Phase 3 (v3.0.0 Cloud-Native K8s, Terraform & Debezium CDC) Core Merged (75%)`  
> An end-to-end **Database Reliability Engineering (DBRE)** and **Cloud-Native Data Platform**, combining a 7-tier Python/FastAPI control plane, **PostgreSQL 19.0 High Availability** across **Kubernetes (CloudNativePG)** and **Docker (Patroni)**, **Terraform IaC**, real-time **Debezium 3.0 + Redpanda CDC**, and **PostgreSQL 19 RLS** multi-tenancy—verified across **17 SRE debugging drills**.

---

## 1. Executive Overview
**ClinicEnterprise** demonstrates clean Object-Oriented architecture, defense-in-depth data security, and production database reliability across three progressive phases:
- **Phase 1 (Completed — Nov 2026, Tagged `v1.0.0`):** 7-Tier Python OOP Data Pipeline on an 11-table SQL Server database (benchmarked with **100,000+ patient records**), featuring Pydantic boundary validation, GDPR PII masking, Dependency Injection, parameterized repositories, structured logging, automated `pytest` (24 unit & API tests) & `Ruff` SAST CI gates, Parquet exports, and a hardened `FastAPI` DBRE control plane (`X-API-Key` auth via `secrets.compare_digest()`, `chmod 600` secret isolation, and headless Linux `cron`).
- **Phase 2 (Completed — Dec 2026, Tagged `v2.0.0`):** Full migration to native Linux Docker Engine CE & **PostgreSQL 19.0 High Availability** — dual-backend `psycopg3` repositories, global FastAPI `503` outage handler, **500,001-row** benchmark dataset, **3-node Patroni 4.1.5 + `etcd` + HAProxy 3.0** cluster, **PgBouncer** transaction pooling, **pgBackRest 2.60.1 + RustFS (S3)** Point-in-Time Recovery, and **Prometheus + `postgres_exporter` + Grafana v13.3.2** observability.
- **Phase 3 (Core Merged — Dec 2026, `v3.0.0` 75% Complete):** Cloud-native evolution on a 4-node **Kubernetes (`k3d` v1.35.5)** cluster provisioned via modular **Terraform IaC (`v1.17.3`)** with Zero-Trust `NetworkPolicy` firewalls, **CloudNativePG (`v1.30.2`)** 3-node PostgreSQL 19.0 HA + 2-instance TLS PgBouncer pooler, **Debezium 3.0 + Redpanda** real-time `pgoutput` CDC with live GDPR PII masking (`***MASKED_GDPR***`) into a **Bronze/Silver/Gold Parquet** Medallion lakehouse, fail-closed **PostgreSQL 19 Row-Level Security (RLS)** multi-tenancy, an automated **Index/Bloat/Slot Advisor**, and a **Zero-Downtime SQL Migration CI Gate**.

> **Operations, Architecture & SRE Postmortems:** Full references live in [`RUNBOOK.md`](RUNBOOK.md), [`docs/HLD.md`](docs/HLD.md), [`docs/FullApplicationFlow.md`](docs/FullApplicationFlow.md), [`docs/SECURITY.md`](docs/SECURITY.md), [`docs/PHASE2_DEBUG_LOG.md`](docs/PHASE2_DEBUG_LOG.md), and [`docs/PHASE3_DEBUG_LOG.md`](docs/PHASE3_DEBUG_LOG.md).

---

## 2. Cloud-Native Kubernetes & CDC Architecture (`v3.0.0`)

```mermaid
flowchart TD
    subgraph IaC ["Terraform IaC (v1.17.3) & Zero-Trust Security"]
        TF["Modular Terraform (kubernetes + helm)<br/>4 Namespaces, Least-Privilege ServiceAccounts,<br/>Default-Deny NetworkPolicy & K8s Secrets"]
    end

    subgraph K8sDB ["clinic-db Namespace — CloudNativePG v1.30.2 (PG 19.0 HA)"]
        PGB["HA PgBouncer Pooler (2 Replicas)<br/>TLS sslmode=require (:5432)"]
        PG1[("clinic-pg-1<br/>Primary / Standby")]
        PG2[("clinic-pg-2<br/>Primary / Standby")]
        PG3[("clinic-pg-3<br/>Standby (Anti-Affinity)")]
        RLS["PG 19 Row-Level Security (RLS)<br/>Fail-Closed Multi-Tenant Guard"]
        PGB --> PG1
        PG1 <--> PG2
        PG1 <--> PG3
        PG1 --- RLS
    end

    subgraph CDC ["clinic-cdc Namespace — Real-Time Streaming & Lakehouse"]
        DEB["Debezium 3.0 Connect<br/>TLS pgoutput + MaskField GDPR SMT"]
        RP["Redpanda v24.3.1<br/>Kafka-Compatible Broker"]
        MED["Python Medallion Sink<br/>Bronze -> Silver (Deduped) -> Gold Parquet"]
        DEB --> RP --> MED
    end

    subgraph Ops ["CI/CD & DBRE Automation"]
        ADV["PG 19 Index/Bloat/Slot Advisor<br/>scripts/pg_advisor.sql"]
        CI["GitHub Actions CI<br/>Ruff SAST + Pytest + Zero-Downtime SQL Gate"]
    end

    TF --> K8sDB
    TF --> CDC
    PG1 -->|"WAL Logical Slot (clinic_cdc_slot)"| DEB
    PG1 --> ADV
q


cd ~/projects/ClinicEnterprise && git add README.md && git commit -m "Upgrade README.md to v3.0.0 & fix CI badge" && git push origin main

exit
q
q
q

