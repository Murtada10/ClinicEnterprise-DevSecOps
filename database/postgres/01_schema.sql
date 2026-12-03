-- ClinicEnterprise v2.0 — 11-Table Normalized Schema (PostgreSQL 19)

CREATE SCHEMA IF NOT EXISTS clinic;

CREATE TABLE IF NOT EXISTS clinic.departments (
    id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(150) NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by  VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at TIMESTAMPTZ,
    modified_by VARCHAR(100),
    is_deleted  BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.clinic_rooms (
    id            INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_number   VARCHAR(50) NOT NULL,
    is_available  BOOLEAN NOT NULL DEFAULT TRUE,
    department_id INTEGER REFERENCES clinic.departments(id) ON DELETE SET NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by    VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at   TIMESTAMPTZ,
    modified_by   VARCHAR(100),
    is_deleted    BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.doctors (
    id               INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name       VARCHAR(100) NOT NULL,
    last_name        VARCHAR(100) NOT NULL,
    specialization   VARCHAR(150) NOT NULL,
    license_number   VARCHAR(100) NOT NULL DEFAULT '',
    consultation_fee NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (consultation_fee >= 0),
    department_id    INTEGER REFERENCES clinic.departments(id) ON DELETE RESTRICT,
    phone_number     VARCHAR(30) NOT NULL DEFAULT '',
    email            VARCHAR(255),
    is_active        BOOLEAN NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by       VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at      TIMESTAMPTZ,
    modified_by      VARCHAR(100),
    is_deleted       BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.doctor_shifts (
    id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    doctor_id   INTEGER NOT NULL REFERENCES clinic.doctors(id) ON DELETE CASCADE,
    day_of_week SMALLINT NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
    start_time  TIME NOT NULL,
    end_time    TIME NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by  VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at TIMESTAMPTZ,
    modified_by VARCHAR(100),
    is_deleted  BOOLEAN NOT NULL DEFAULT FALSE,
    CHECK (end_time > start_time)
);

CREATE TABLE IF NOT EXISTS clinic.patients (
    id                      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name              VARCHAR(100) NOT NULL,
    last_name               VARCHAR(100) NOT NULL,
    date_of_birth           DATE NOT NULL,
    blood_type              VARCHAR(10) NOT NULL DEFAULT 'Unknown',
    medical_history_summary TEXT NOT NULL DEFAULT '',
    phone_number            VARCHAR(30) NOT NULL,
    email                   VARCHAR(255),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by              VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at             TIMESTAMPTZ,
    modified_by             VARCHAR(100),
    is_deleted              BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.appointments (
    id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    patient_id     INTEGER NOT NULL REFERENCES clinic.patients(id) ON DELETE RESTRICT,
    doctor_id      INTEGER NOT NULL REFERENCES clinic.doctors(id) ON DELETE RESTRICT,
    scheduled_date TIMESTAMPTZ NOT NULL,
    start_time     TIMESTAMPTZ NOT NULL,
    end_time       TIMESTAMPTZ NOT NULL,
    status         VARCHAR(30) NOT NULL DEFAULT 'Scheduled',
    notes          TEXT NOT NULL DEFAULT '',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by     VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at    TIMESTAMPTZ,
    modified_by    VARCHAR(100),
    is_deleted     BOOLEAN NOT NULL DEFAULT FALSE,
    CHECK (end_time >= start_time)
);

CREATE TABLE IF NOT EXISTS clinic.medical_records (
    id              INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    patient_id      INTEGER NOT NULL REFERENCES clinic.patients(id) ON DELETE RESTRICT,
    diagnosis       TEXT NOT NULL,
    known_allergies TEXT NOT NULL DEFAULT '',
    clinical_notes  TEXT NOT NULL DEFAULT '',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by      VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at     TIMESTAMPTZ,
    modified_by     VARCHAR(100),
    is_deleted      BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.medications (
    id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name           VARCHAR(150) NOT NULL,
    dosage         VARCHAR(100) NOT NULL,
    manufacturer   VARCHAR(150) NOT NULL DEFAULT '',
    stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    unit_price     NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (unit_price >= 0),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by     VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at    TIMESTAMPTZ,
    modified_by    VARCHAR(100),
    is_deleted     BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.prescriptions (
    id                  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    patient_id          INTEGER NOT NULL REFERENCES clinic.patients(id) ON DELETE RESTRICT,
    medication_id       INTEGER NOT NULL REFERENCES clinic.medications(id) ON DELETE RESTRICT,
    appointment_id      INTEGER REFERENCES clinic.appointments(id) ON DELETE SET NULL,
    dosage_instructions TEXT NOT NULL,
    start_date          TIMESTAMPTZ NOT NULL,
    end_date            TIMESTAMPTZ NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by          VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at         TIMESTAMPTZ,
    modified_by         VARCHAR(100),
    is_deleted          BOOLEAN NOT NULL DEFAULT FALSE,
    CHECK (end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS clinic.invoices (
    id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appointment_id INTEGER NOT NULL REFERENCES clinic.appointments(id) ON DELETE RESTRICT,
    patient_id     INTEGER NOT NULL REFERENCES clinic.patients(id) ON DELETE RESTRICT,
    total_amount   NUMERIC(12, 2) NOT NULL CHECK (total_amount >= 0),
    amount_paid    NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (amount_paid >= 0),
    payment_method VARCHAR(30),
    issue_date     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    due_date       TIMESTAMPTZ NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by     VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at    TIMESTAMPTZ,
    modified_by    VARCHAR(100),
    is_deleted     BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS clinic.payment_transactions (
    id               INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    invoice_id       INTEGER NOT NULL REFERENCES clinic.invoices(id) ON DELETE RESTRICT,
    amount_paid      NUMERIC(12, 2) NOT NULL CHECK (amount_paid > 0),
    method           VARCHAR(30) NOT NULL,
    transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    reference_number VARCHAR(100) NOT NULL,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by       VARCHAR(100) NOT NULL DEFAULT 'system',
    modified_at      TIMESTAMPTZ,
    modified_by      VARCHAR(100),
    is_deleted       BOOLEAN NOT NULL DEFAULT FALSE
);

-- Least-privilege grants on clinic schema (no DDL / DROP rights for app role)
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA clinic TO clinic_app_rw;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA clinic TO clinic_app_rw;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA clinic TO clinic_app_rw;
ALTER DEFAULT PRIVILEGES IN SCHEMA clinic GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO clinic_app_rw;
ALTER DEFAULT PRIVILEGES IN SCHEMA clinic GRANT USAGE, SELECT ON SEQUENCES TO clinic_app_rw;
