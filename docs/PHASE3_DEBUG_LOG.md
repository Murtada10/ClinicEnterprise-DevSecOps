# Phase 3 (v3.0.0) — Cloud-Native Kubernetes, Terraform & Debezium SRE Drill Log

| Drill | Scope | Verified Result |
| :--- | :--- | :--- |
| **Drill #13 (`P3-05`)** | Terraform IaC Drift & Full Rebuild | Deleted `default-deny-ingress`, caught via `terraform plan`, full `destroy` + `apply` rebuilt 10 resources in **6.62s** with **0 drift**. |
| **Drill #14 (`P3-10`)** | K8s Primary Pod Kill & Auto-Failover | Force-killed `clinic-pg-2` (`--grace-period=0`); CloudNativePG promoted `clinic-pg-1` in **21s RTO**, **RPO = 0** (3/3 rows via TLS `clinic-pg-pooler-rw`), old pod self-healed in **12s**. |
| **Drill #16 (`P3-16`)** | Debezium WAL Slot Bloat & Recovery | Paused Debezium during 10,000-row burst → **18 MB** retained WAL lag on `clinic_cdc_slot`; resumed → drained to **0 bytes** in <8s; Medallion sink produced **10,003 Bronze → 10,002 Silver (0 unmasked PII)** Parquet. |
| **Drill #18 (`P3-23`)** | PostgreSQL 19 RLS Multi-Tenancy Pen-Test | Verified fail-closed (`0` rows without tenant), strict tenant scoping (`WAW` vs `RUH`), and **`DELETE 0`** on cross-tenant attack as `clinic_app`. |
| **Drill #15 (`P3-11`)** | K8s Barman Cloud S3 PITR | Installed `cert-manager v1.20.0` + Barman Cloud CNPG-I plugin `v0.16.0` + RustFS S3 `ObjectStore`; caught implicit-transaction `psql -c` timestamp gotcha; isolated `clinic-pg-pitr-restore` Cluster recovered dropped `WAW-PITR-001` from S3. |
| **Drill #17 (`P3-20`)** | K8s Rolling PG Update & HPA | Rolled `shared_buffers=160MB` & `work_mem=16MB` across 3-node `clinic-pg` in **47s** (`clinic-pg-1 -> clinic-pg-2`, 0 PgBouncer restarts); verified Prometheus `cnpg_collector_up=1` + 3 Alertmanager rules + 2-replica FastAPI HPA (`200 OK`). |
