# ClinicEnterprise Production Incident Runbook (v3.0.0)

## 1. CloudNativePG Primary Pod Failure (Kubernetes HA)
- **Verify cluster state:** `kubectl get cluster clinic-pg -n clinic-db` & `kubectl get pods -n clinic-db -o wide`
- **Verify active Primary:** `kubectl get cluster clinic-pg -n clinic-db -o jsonpath='{.status.currentPrimary}'`
- **Expected SLA:** Automatic promotion in ~21s (`RPO = 0`) with zero app config changes via `clinic-pg-pooler-rw`.

## 2. Debezium Logical Replication Slot WAL Bloat
- **Diagnose lag:** Run `scripts/pg_advisor.sql` Section 3 against the Primary.
- **Check connector status:** `kubectl exec -n clinic-cdc <debezium-pod> -- curl -s http://127.0.0.1:8083/connectors/clinic-pg-cdc-connector/status`
- **Recover:** Resume connector (`PUT .../resume`) and confirm `pending_wal_lag` drains to `0 bytes`.

## 3. Terraform Infrastructure Drift / Deleted Firewall
- **Detect drift:** `cd infra/terraform && terraform plan -detailed-exitcode`
- **Remediate:** `terraform apply` restores missing `NetworkPolicy`, `ServiceAccount`, or `Secret` objects in <10s.

## 4. Multi-Tenant RLS Audit
- **Verify fail-closed isolation:** Run `SELECT count(*) FROM public.tenant_patients;` as `clinic_app` without `app.current_tenant` set (must return `0`).
