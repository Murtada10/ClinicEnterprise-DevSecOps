-- Phase 3 (P3-21): Multi-Tenant PostgreSQL 19 Row-Level Security (RLS)
CREATE TABLE IF NOT EXISTS public.tenant_patients (
    patient_id   SERIAL PRIMARY KEY,
    tenant_id    TEXT NOT NULL,
    patient_code TEXT NOT NULL,
    diagnosis    TEXT NOT NULL,
    created_at   TIMESTAMPTZ DEFAULT now()
);

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.tenant_patients TO clinic_app;
GRANT USAGE, SELECT ON SEQUENCE public.tenant_patients_patient_id_seq TO clinic_app;

ALTER TABLE public.tenant_patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tenant_patients FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS tenant_isolation_policy ON public.tenant_patients;
CREATE POLICY tenant_isolation_policy ON public.tenant_patients
    USING (tenant_id = current_setting('app.current_tenant', true))
    WITH CHECK (tenant_id = current_setting('app.current_tenant', true));
