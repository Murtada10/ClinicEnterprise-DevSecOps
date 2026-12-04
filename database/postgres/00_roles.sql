-- Least-privilege RBAC for ClinicEnterprise PostgreSQL 19
-- Password is supplied at runtime via psql variable :app_password (never hardcoded in Git)

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'clinic_app_rw') THEN
        CREATE ROLE clinic_app_rw NOLOGIN;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'clinic_monitor_ro') THEN
        CREATE ROLE clinic_monitor_ro NOLOGIN;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'clinic_app_user') THEN
        CREATE ROLE clinic_app_user LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT;
    END IF;
END
$$;

-- Apply password from runtime psql variable and inherit least-privilege group roles
ALTER ROLE clinic_app_user WITH INHERIT PASSWORD :'app_password';
GRANT pg_monitor TO clinic_monitor_ro;
GRANT clinic_app_rw, clinic_monitor_ro TO clinic_app_user;
GRANT CONNECT ON DATABASE clinicdb TO clinic_app_user;
