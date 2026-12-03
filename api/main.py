import logging
import os
from collections.abc import Generator
from datetime import UTC, datetime

import psycopg
from dotenv import load_dotenv
from fastapi import Depends, FastAPI, HTTPException, Request, Security
from fastapi.responses import JSONResponse

from api.security import verify_api_key
from infrastructure.database import DatabaseConnection
from infrastructure.postgres_database import PostgresDatabaseConnection
from ingestion.appointment_parquet_exporter import AppointmentParquetExporter
from repositories.appointment_repository import AppointmentRepository
from repositories.database_health_repository import DatabaseHealthRepository
from repositories.doctor_repository import DoctorRepository
from repositories.postgres.appointment_repository import PostgresAppointmentRepository
from repositories.postgres.database_health_repository import (
    PostgresDatabaseHealthRepository,
)
from repositories.postgres.doctor_repository import PostgresDoctorRepository
from services.clinic_service import ClinicService

load_dotenv(".env")
logger = logging.getLogger(__name__)
app = FastAPI(title="ClinicEnterprise API")


@app.exception_handler(psycopg.OperationalError)
def handle_db_unavailable(_request: Request, _exc: psycopg.OperationalError):
    logger.error("PostgreSQL connection unavailable.")
    return JSONResponse(status_code=503, content={"detail": "Database unavailable."})


def get_clinic_service() -> Generator[ClinicService, None, None]:
    backend = os.getenv("DB_BACKEND", "postgres").lower()
    if backend == "sqlserver":
        with DatabaseConnection() as db:
            yield ClinicService(
                DoctorRepository(db),
                AppointmentRepository(db),
                DatabaseHealthRepository(db),
            )
        return

    with PostgresDatabaseConnection() as db:
        yield ClinicService(
            PostgresDoctorRepository(db),
            PostgresAppointmentRepository(db),
            PostgresDatabaseHealthRepository(db),
        )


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


@app.get("/dbre/health")
def dbre_health(
    _: str = Security(verify_api_key),
    service: ClinicService = Depends(get_clinic_service),
):
    return service.get_database_health()


@app.post("/de/trigger-parquet-export")
def trigger_parquet_export(
    _: str = Security(verify_api_key),
    service: ClinicService = Depends(get_clinic_service),
):
    since_date = datetime(2000, 1, 1, tzinfo=UTC)
    records = service.appointment_repo.get_updates_since(since_date)
    output_dir = os.getenv("PARQUET_OUTPUT_DIR", "parquet_debug_output")
    hash_salt = os.getenv("PII_HASH_SALT", "dev-local-salt")
    exported_count = AppointmentParquetExporter(output_dir, hash_salt).export(records)
    return {
        "status": "completed",
        "exported_count": exported_count,
        "output_dir": output_dir,
    }
