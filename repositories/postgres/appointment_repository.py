from datetime import datetime

from infrastructure.postgres_database import PostgresDatabaseConnection
from models.appointment import Appointment
from models.doctor import Doctor


class PostgresAppointmentRepository:
    def __init__(self, db: PostgresDatabaseConnection) -> None:
        self.db = db

    def get_by_id(self, appointment_id: int) -> Appointment | None:
        sql = """
            SELECT
                a.id, a.patient_id, a.doctor_id, a.scheduled_date, a.status, a.notes,
                d.first_name, d.last_name, d.specialization, d.is_active
            FROM clinic.appointments a
            INNER JOIN clinic.doctors d ON a.doctor_id = d.id
            WHERE a.id = %s AND a.is_deleted = FALSE
        """
        with self.db.get_connection().cursor() as cur:
            cur.execute(sql, (appointment_id,))
            row = cur.fetchone()
        if not row:
            return None
        doctor = Doctor(
            id=row[2],
            first_name=row[6],
            last_name=row[7],
            specialty=row[8],
            is_active=bool(row[9]),
        )
        return Appointment(
            id=row[0],
            patient_id=row[1],
            doctor_id=row[2],
            appointment_date=row[3],
            status=row[4],
            notes=row[5],
            doctor=doctor,
        )

    def get_updates_since(self, since_date: datetime) -> list[dict]:
        sql = """
            SELECT
                a.id, a.patient_id, a.doctor_id, a.scheduled_date, a.status, a.notes,
                p.phone_number
            FROM clinic.appointments a
            INNER JOIN clinic.patients p ON a.patient_id = p.id
            WHERE a.scheduled_date >= %s AND a.is_deleted = FALSE
            ORDER BY a.scheduled_date ASC
        """
        with self.db.get_connection().cursor() as cur:
            cur.execute(sql, (since_date,))
            rows = cur.fetchall()
        return [
            {
                "appointment_id": r[0],
                "patient_id": r[1],
                "doctor_id": r[2],
                "appointment_date": r[3].isoformat(),
                "status": r[4],
                "notes": r[5],
                "patient_phone": r[6],
            }
            for r in rows
        ]
