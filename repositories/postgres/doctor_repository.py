from infrastructure.postgres_database import PostgresDatabaseConnection
from models.doctor import Doctor


class PostgresDoctorRepository:
    def __init__(self, db: PostgresDatabaseConnection) -> None:
        self.db = db

    def get_by_id(self, doctor_id: int) -> Doctor | None:
        sql = """
            SELECT id, first_name, last_name, specialization, is_active
            FROM clinic.doctors
            WHERE id = %s AND is_deleted = FALSE
        """
        with self.db.get_connection().cursor() as cur:
            cur.execute(sql, (doctor_id,))
            row = cur.fetchone()
        if not row:
            return None
        return Doctor(
            id=row[0],
            first_name=row[1],
            last_name=row[2],
            specialty=row[3],
            is_active=bool(row[4]),
        )

    def insert(self, doctor: Doctor) -> int:
        sql = """
            INSERT INTO clinic.doctors (first_name, last_name, specialization, is_active)
            VALUES (%s, %s, %s, %s)
            RETURNING id
        """
        conn = self.db.get_connection()
        try:
            with conn.cursor() as cur:
                cur.execute(
                    sql,
                    (doctor.first_name, doctor.last_name, doctor.specialty, doctor.is_active),
                )
                new_id = cur.fetchone()[0]
            conn.commit()
            return int(new_id)
        except Exception:
            conn.rollback()
            raise
