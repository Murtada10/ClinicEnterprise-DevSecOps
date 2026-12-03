# Phase 2 SRE Debug Log (Root Cause Analysis)

## RCA-001 — `pg_hba.conf` Connection Rejection & SIGHUP Reload (2026-12-03)
- **Stage / Service:** Day 2 (`P2-12` Drill #1) — `pg-node-1` (PostgreSQL 19.0)
- **Symptom:** `FATAL: pg_hba.conf rejects connection for host "172.18.0.2", user "postgres", database "clinicdb", no encryption`
- **Diagnostic Commands:** `docker compose logs --tail=10 pg-node-1` and `tail -n 15 /var/lib/postgresql/19/docker/pg_hba.conf`
- **Root Cause:** `pg_hba.conf` evaluates rules top-down (first-match-wins). Docker bridge connections (`172.18.0.2`) did not match `127.0.0.1/32 trust` and hit the catch-all rule changed to `reject`.
- **Fix Applied:** Restored `host all all all scram-sha-256` from backup and ran `SELECT pg_reload_conf();` (SIGHUP reload with zero container restart).
- **Interview & SaaS Takeaway:** Always inspect PostgreSQL server logs before blaming application code; reload auth changes online via `pg_reload_conf()` to avoid dropping active clinic connections.
