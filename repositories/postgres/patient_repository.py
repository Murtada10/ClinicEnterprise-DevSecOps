from datetime import datetime

from infrastructure.postgres_database import PostgresDatabaseConnection
from models.patient import Patient


class PostgresPatientRepository:
    def __init__(self, db: PostgresDatabaseConnection) -> None:
        self.db = db

    def get_patient_by_id(self, patient_id: int) -> Patient | None:
        sql = """
            SELECT id, first_name, last_name, phone_number, date_of_birth
            FROM clinic.patients
            WHERE id = %s AND is_deleted = FALSE
        """
        with self.db.get_connection().cursor() as cur:
            cur.execute(sql, (patient_id,))
            row = cur.fetchone()
        if not row:
            return None
        dob = row[4]
        if not isinstance(dob, datetime):
            dob = datetime(dob.year, dob.month, dob.day)
        return Patient(
            id=row[0],
            first_name=row[1],
            last_name=row[2],
            phone_number=row[3],
            date_of_birth=dob,
        )
