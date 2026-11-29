import logging
import uvicorn

from fastapi import Depends, FastAPI, HTTPException, Security

from api.security import verify_api_key
from infrastructure.database import DatabaseConnection
from ingestion.appointment_parquet_exporter import AppointmentParquetExporter
from ingestion.external_doctor_api_client import ExternalDoctorApiClient
from models.doctor import Doctor
from repositories.appointment_repository import AppointmentRepository
from repositories.database_health_repository import DatabaseHealthRepository
from repositories.doctor_repository import DoctorRepository
from repositories.patient_repository import PatientRepository
from services.clinic_service import ClinicService


app = FastAPI(title="ClinicEnterprise API")


def get_clinic_service() -> ClinicService:
    db = DatabaseConnection()
    doctor_repo = DoctorRepository(db)
    appointment_repo = AppointmentRepository(db)
    health_repo = DatabaseHealthRepository(db)
    return ClinicService(doctor_repo, appointment_repo, health_repo)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/doctors/{doctor_id}")
def get_doctor(doctor_id: int, service: ClinicService = Depends(get_clinic_service)):
    try:
        return service.get_active_doctor(doctor_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@app.get("/appointments/{appointment_id}")
def get_appointment(
    appointment_id: int, service: ClinicService = Depends(get_clinic_service)
):
    try:
        return service.get_appointment_details(appointment_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@app.get("/health/db")
def database_health(service: ClinicService = Depends(get_clinic_service)):
    return service.get_database_health()


@app.get("/dbre/health")
def dbre_health(
    _: str = Security(verify_api_key),
    service: ClinicService = Depends(get_clinic_service),
):
    return service.get_database_health()


@app.post("/de/trigger-parquet-export")
def trigger_parquet_export(_: str = Security(verify_api_key)):
    return {"status": "accepted", "detail": "Parquet export triggered."}


def test_repository():
    print("--- Testing Tier 3 (Patient Repository) ---")
    try:
        with DatabaseConnection() as db:
            repo = PatientRepository(db)
            patient = repo.get_patient_by_id(100000)

            if patient:
                print("Successfully fetched via PatientRepository!")
                print(f"Patient Name: {patient.full_name}")
                print(f"Is Adult: {patient.is_adult}")
                print(f"Masked Phone (GDPR Safe): {patient.masked_phone()}")
            else:
                print("Patient ID not found.")
    except Exception as e:
        print(f"Repository Test Failed: {e}")


def test_doctor_rollback():
    print("--- Testing Tier 3 Part B (DoctorRepository Rollback) ---")
    test_doctor = Doctor(
        id=1,
        first_name="Test",
        last_name="Rollback",
        specialty="Cardiology",
        is_active=True,
    )

    try:
        with DatabaseConnection() as db:
            repo = DoctorRepository(db)
            repo.insert(test_doctor)
            print("Doctor inserted successfully.")
    except Exception as e:
        print(f"Caught expected error after rollback: {e}")


def test_database_health():
    print("--- Testing Tier 3 Part C (DatabaseHealthRepository DMV) ---")
    try:
        with DatabaseConnection() as db:
            repo = DatabaseHealthRepository(db)
            stats = repo.get_connection_stats()
            print(f"Live SQL Server DMV Stats: {stats}")
    except Exception as e:
        print(f"Health Check Failed: {e}")


def test_clinic_service():
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
    )
    print("--- Testing Tier 4 (ClinicService DI & GDPR Logging) ---")
    try:
        with DatabaseConnection() as db:
            doctor_repo = DoctorRepository(db)
            appointment_repo = AppointmentRepository(db)
            health_repo = DatabaseHealthRepository(db)

            service = ClinicService(doctor_repo, appointment_repo, health_repo)
            doctor = service.get_active_doctor(1)
            print(f"Active doctor returned: id={doctor.id}, active={doctor.is_active}")
    except ValueError as e:
        print(f"Business rule triggered: {e}")


def test_external_doctor_api():
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
    )
    print("--- Testing Tier 6 Part A (ExternalDoctorApiClient) ---")
    client = ExternalDoctorApiClient(
        base_url="https://jsonplaceholder.typicode.com",
        timeout=10,
    )
    records = client.fetch_doctors(endpoint="/users")
    print(f"Successfully received {len(records)} records over HTTPS.")


def test_parquet_export():
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
    )
    print("--- Testing Tier 6 Part B (AppointmentParquetExporter) ---")
    sample_records = [
        {
            "appointment_id": 101,
            "doctor_id": 1,
            "appointment_date": "2026-11-28 10:00:00",
            "patient_phone": "0521234482",
        },
        {
            "appointment_id": 102,
            "doctor_id": 2,
            "appointment_date": "2026-11-29 14:30:00",
            "patient_phone": "0559876543",
        },
    ]

    exporter = AppointmentParquetExporter(
        output_dir="parquet_debug_output",
        hash_salt="dev-test-salt",
    )
    count = exporter.export(sample_records)
    print(f"Exported {count} appointment records into partitioned Parquet folders.")


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8000)