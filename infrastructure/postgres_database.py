import os
from typing import Self

import psycopg
from dotenv import load_dotenv


class PostgresDatabaseConnection:
    """Manages PostgreSQL 19 connection lifecycle via psycopg3 context manager."""

    def __init__(self) -> None:
        load_dotenv(".env")
        self.host = os.getenv("PGHOST", "127.0.0.1")
        self.port = os.getenv("PGPORT", "5432")
        self.database = os.getenv("PGDATABASE", "clinicdb")
        self.user = os.getenv("PGUSER", "clinic_app_user")
        self.password = os.getenv("PGPASSWORD") or os.getenv("POSTGRES_APP_PASSWORD", "")
        self.connection: psycopg.Connection | None = None

    def get_connection(self) -> psycopg.Connection:
        if self.connection is None or self.connection.closed:
            self.connection = psycopg.connect(
                host=self.host,
                port=self.port,
                dbname=self.database,
                user=self.user,
                password=self.password,
                connect_timeout=5,
            )
        return self.connection

    def close(self) -> None:
        if self.connection is not None and not self.connection.closed:
            self.connection.close()
            self.connection = None

    def __enter__(self) -> Self:
        self.get_connection()
        return self

    def __exit__(self, exc_type, exc_val, exc_tb) -> None:
        self.close()
