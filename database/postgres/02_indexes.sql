-- Partial Covering Indexes (PostgreSQL equivalent of SQL Server Filtered Indexes)

CREATE INDEX IF NOT EXISTS idx_patients_active_covering
    ON clinic.patients (id)
    INCLUDE (first_name, last_name, date_of_birth, phone_number, email, created_at)
    WHERE is_deleted = FALSE;

CREATE INDEX IF NOT EXISTS idx_patients_phone_active
    ON clinic.patients (phone_number)
    INCLUDE (id, first_name, last_name, date_of_birth)
    WHERE is_deleted = FALSE;

CREATE INDEX IF NOT EXISTS idx_patients_email_active
    ON clinic.patients (email)
    INCLUDE (id, first_name, last_name)
    WHERE is_deleted = FALSE AND email IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_appointments_scheduled_active
    ON clinic.appointments (scheduled_date, status)
    INCLUDE (patient_id, doctor_id, start_time, end_time)
    WHERE is_deleted = FALSE;

CREATE INDEX IF NOT EXISTS idx_invoices_patient_active
    ON clinic.invoices (patient_id, issue_date)
    INCLUDE (total_amount, amount_paid, payment_method)
    WHERE is_deleted = FALSE;

-- Explicit Foreign Key Indexes (PostgreSQL does not auto-index FKs)
CREATE INDEX IF NOT EXISTS idx_doctors_department_id ON clinic.doctors (department_id);
CREATE INDEX IF NOT EXISTS idx_appointments_patient_id ON clinic.appointments (patient_id);
CREATE INDEX IF NOT EXISTS idx_appointments_doctor_id ON clinic.appointments (doctor_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_patient_id ON clinic.prescriptions (patient_id);
CREATE INDEX IF NOT EXISTS idx_payment_transactions_invoice_id ON clinic.payment_transactions (invoice_id);
