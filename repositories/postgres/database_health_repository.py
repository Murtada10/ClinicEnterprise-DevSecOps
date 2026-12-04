from infrastructure.postgres_database import PostgresDatabaseConnection


class PostgresDatabaseHealthRepository:
    def __init__(self, db: PostgresDatabaseConnection) -> None:
        self.db = db

    def get_connection_stats(self) -> dict[str, int]:
        sql = """
            SELECT
                COUNT(*) AS total_sessions,
                COUNT(*) FILTER (WHERE state = 'active') AS active_sessions
            FROM pg_stat_activity
            WHERE backend_type = 'client backend'
        """
        with self.db.get_connection().cursor() as cur:
            cur.execute(sql)
            row = cur.fetchone()
        return {
            "total_sessions": int(row[0]) if row else 0,
            "active_sessions": int(row[1]) if row and row[1] is not None else 0,
        }
