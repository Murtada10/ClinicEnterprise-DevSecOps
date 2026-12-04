# Phase 2 SRE Debug Log (Root Cause Analysis)

## RCA-001 — `pg_hba.conf` Connection Rejection & SIGHUP Reload (2026-12-03)
- **Stage / Service:** Day 2 (`P2-12` Drill #1) — `pg-node-1` (PostgreSQL 19.0)
- **Symptom:** `FATAL: pg_hba.conf rejects connection for host "172.18.0.2", user "postgres", database "clinicdb", no encryption`
- **Diagnostic Commands:** `docker compose logs --tail=10 pg-node-1` and `tail -n 15 /var/lib/postgresql/19/docker/pg_hba.conf`
- **Root Cause:** `pg_hba.conf` evaluates rules top-down (first-match-wins). Docker bridge connections (`172.18.0.2`) did not match `127.0.0.1/32 trust` and hit the catch-all rule changed to `reject`.
- **Fix Applied:** Restored `host all all all scram-sha-256` from backup and ran `SELECT pg_reload_conf();` (SIGHUP reload with zero container restart).
- **Interview & SaaS Takeaway:** Always inspect PostgreSQL server logs before blaming application code; reload auth changes online via `pg_reload_conf()` to avoid dropping active clinic connections.

---

## Stage 3 — PostgreSQL 19 Observability, Locks & MVCC Bloat (2026-12-04)

### Bonus Incident — `postgresql.auto.conf` List-Quoting Crash Loop (`P2-21`)
- **Symptom:** `pg-node-1` entered a restart loop with `FATAL: could not access file "pg_stat_statements,auto_explain": No such file or directory`.
- **Root Cause:** Passing a single comma-delimited string to `ALTER SYSTEM SET shared_preload_libraries` caused PostgreSQL to treat it as one literal filename instead of two libraries (`GUC_LIST_INPUT`).
- **Resolution:** Mounted the existing Docker volume via a temporary shell (`docker compose run --rm --entrypoint sh pg-node-1`), fixed `postgresql.auto.conf` to `shared_preload_libraries = 'pg_stat_statements, auto_explain'`, and restarted with zero data loss.

### Drill #6 — Live Blocking Lock Triage (`P2-22`)
- **Benchmark Setup:** Loaded 500,000 synthetic patients via `psycopg3` `COPY FROM STDIN` (`scripts/load_synthetic_500k.py`) in `5.21s` (`500,001` rows, `258 MB`). Indexed lookup (`idx_patients_phone_active`): `0.30 ms` vs. unindexed `ILIKE` Parallel Seq Scan: `153.26 ms` (auto-captured by `auto_explain` at `50ms`).
- **Symptom:** Session `PID 214` held an uncommitted `UPDATE` on `clinic.patients (id = 1)`, blocking `PID 221` (`wait_event_type = Lock`, `wait_event = transactionid`, `pg_blocking_pids = {214}`).
- **Resolution:** Diagnosed live lock chain via `pg_stat_activity` + `pg_blocking_pids(pid)`; verified clean rollback of blocker and unblock of `PID 221` (`Ahmed Hassan` -> `blood_type = 'A+'`).

### Drill #7 — MVCC Bloat, `VACUUM ANALYZE`, & PostgreSQL 19 `REPACK (CONCURRENTLY)` (`P2-23`)
- **Symptom:** Bulk updating 250,000 rows created `250,002` dead tuples (`33.33%`) and grew `clinic.patients` from `258 MB` to `421 MB` (`149 MB` table only, `19,121` pages).
- **Finding:** Standard `VACUUM ANALYZE` reduced `n_dead_tup` to `0`, but disk size remained `421 MB` (`0 MB` returned to OS).
- **Resolution:** Executed PostgreSQL 19 online `REPACK (CONCURRENTLY, VERBOSE, ANALYZE) clinic.patients` — compacted `19,121 -> 13,052` pages in `0.40s` without blocking reads/writes, shrinking table size `149 MB -> 102 MB` and total size `421 MB -> 236 MB` (**185 MB / 44% reclaimed online**).

---

## Stage 4 — 3-Node Patroni PostgreSQL 19 HA, etcd & HAProxy (2026-12-04)

### Drill #8 — Sudden Leader Crash & Automatic Failover (`P2-25`)
- **Setup:** 5-container HA stack (`clinic-etcd`, `patroni1`, `patroni2`, `patroni3`, `clinic-haproxy` on `127.0.0.1:5000` RW / `5001` RO / `7000` Stats) running `PostgreSQL 19.0` + `Patroni 4.1.5` with `max_locks_per_transaction = 128` (commit `5d71b19`).
- **Simulation:** Committed Row 1 on Leader `patroni3` (`172.18.0.4`), then hard-killed it (`docker stop -t 0 patroni3`).
- **Result:** Automatic failover to **`patroni1` (`172.18.0.6`, `TL=2`)** completed in **`33.39s` RTO** with **`RPO = 0`** (both pre-crash Row 1 and post-failover Row 34 verified).

### Drill #9 — Former Leader Auto-Rejoin (`P2-26`)
- **Simulation:** Restarted crashed former Leader `patroni3` (`docker start patroni3`).
- **Result:** Patroni detected `patroni1` as `TL=2` Leader, switched `patroni3` onto Timeline 2 (`started streaming WAL from primary at 0/04000000 on timeline 2`), synced Row 34, and rejoined cleanly as a Streaming Replica (`Lag = 0`).

### Drill #9B — Split-Brain Prevention on `etcd` Quorum Loss (`P2-27B`)
- **Simulation:** Paused `clinic-etcd` for `35s` (> `30s` TTL).
- **Result:** `patroni1` automatically self-demoted to read-only (`pg_is_in_recovery = t`, rejected writes with `ERROR: cannot execute INSERT in a read-only transaction`), and HAProxy marked all 3 primary backends `L7STS/503`. Unpausing `clinic-etcd` healed the cluster automatically to **`TL=3`** (`patroni1` Leader RW, `patroni2` & `patroni3` Streaming Replicas `Lag = 0`).

---

## Stage 5 — PgBouncer Transaction Pooling & Connection Storm (2026-12-04)

### Drill #10 — 150-Client Connection Storm Survival (`P2-29`)
- **Setup:** Added `clinic-pgbouncer` (`edoburu/pgbouncer:latest`) on `127.0.0.1:6432` routing through HAProxy (`5000`) to the active Patroni PostgreSQL 19 Leader (`AUTH_TYPE=scram-sha-256`, `POOL_MODE=transaction`, `MAX_CLIENT_CONN=500`, `DEFAULT_POOL_SIZE=20`, commit `6595f0c`).
- **Simulation:** Fired `150` concurrent Python/`psycopg3` client connections (exceeding PostgreSQL `max_connections = 100`).
- **Result:** Mid-storm PgBouncer cleanly queued clients (`cl_active=20, cl_waiting=100`) while PostgreSQL Primary stayed at **`23` total client backends**. All **`150/150` clients succeeded in `1.80s` with `0` errors**.

---

## Stage 6 — pgBackRest S3 PITR & Prometheus/Grafana Observability (2026-12-04)

### Drill #11 — Accidental `DROP TABLE` & Point-in-Time Recovery from S3 (`P2-30`, `P2-31`)
- **Setup:** Added `pgBackRest 2.60.1` to `clinic-patroni-pg19:latest` and launched `clinic-s3` (`rustfs/rustfs:latest`, bucket `clinic-backups`). Enabled Patroni DCS `archive_mode=on` + `archive_command='pgbackrest --stanza=clinic-ha archive-push %p'` and pushed full backup `20261204-105317F` (`23 MB` -> `2.9 MB` compressed in `4s`).
- **Simulation:** Inserted 3 critical rows (`ORD-101`, `ORD-102`, `ORD-103`) into `pitr_clinical_orders`, recorded microsecond UTC timestamp `2026-12-04 11:56:50.882308+00`, then executed `DROP TABLE pitr_clinical_orders;` + `pg_switch_wal()`.
- **Debugging Lessons:** Fixed `403 SignatureDoesNotMatch` from raw `.env` bash parsing by running restore via `docker compose run --rm --no-deps`, and fixed sub-second timestamp truncation using microsecond UTC precision + 2s buffer.
- **Result:** Restored from S3 into an isolated sandbox container (`archive_mode=off`) without touching the live 3-node HA cluster — all 3 dropped rows (`ORD-101`, `ORD-102`, `ORD-103`) recovered cleanly.

### Drill #12 — Live Prometheus & Grafana Observability Verification (`P2-32`, `P2-33`)
- **Setup:** Added `clinic-pg-exporter` (`prometheuscommunity/postgres-exporter`), `clinic-prometheus` (`127.0.0.1:9090`, 5s scrape), and `clinic-grafana` (`v13.3.2`, `127.0.0.1:3000`, auto-provisioned Prometheus datasource).
- **Result:** Verified `pg_up = 1`, Grafana health `"database": "ok"`, live transaction commit spike captured by Prometheus after 200-tx PgBouncer burst, and tagged Phase 2 complete as `v2.0.0`.
