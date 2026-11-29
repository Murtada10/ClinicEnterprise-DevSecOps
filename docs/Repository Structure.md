ClinicEnterprise-DevSecOps/
├── .github/
│   └── workflows/
│       └── ci.yml                             # Automated GitHub Actions pytest & Ruff CI pipeline
├── api/
│   ├── main.py                                # FastAPI app, DI factory & DBRE/DE endpoints
│   └── security.py                            # X-API-Key auth using secrets.compare_digest()
├── database/
│   └── sqlserver/
│       ├── 01_schema.sql                      # 11-table relational DDL, PK/FK constraints & audit columns
│       └── 02_indexes.sql                     # Filtered Non-Clustered Indexes for 100K+ patient dataset
├── docs/
│   ├── HLD.md                                 # High-Level Design blueprint
│   ├── FullApplicationFlow.md                 # End-to-end execution flow documentation
│   └── SECURITY.md                            # DevSecOps, least-privilege DB & GDPR hardening controls
├── infrastructure/
│   └── database.py                            # SQL Server connection lifecycle via pyodbc & env config
├── ingestion/
│   ├── appointment_parquet_exporter.py        # Partitioned Parquet export & PII hashing
│   └── external_doctor_api_client.py          # Hardened external doctor API ingestion client
├── models/
│   ├── patient.py                             # Pydantic domain model & masked_phone() PII protection
│   ├── doctor.py                              # Doctor domain model & active-status validation
│   ├── appointment.py                         # Appointment domain model & object composition
│   └── invoice.py                             # Invoice domain model & boundary rules
├── repositories/
│   ├── patient_repository.py                  # Parameterized queries (?) & DI
│   ├── doctor_repository.py                   # Doctor data access
│   ├── appointment_repository.py              # Relational joins & incremental extraction
│   └── database_health_repository.py          # SQL Server DMV health telemetry queries
├── services/
│   └── clinic_service.py                      # Business rules, DI coordination & GDPR-safe logging
├── tests/
│   ├── test_clinic_service.py                 # Service unit tests (MagicMock & caplog PII leak checks)
│   ├── test_api.py                            # FastAPI TestClient endpoint & auth tests
│   ├── test_appointment_parquet_exporter.py   # Parquet exporter unit tests
│   └── test_external_doctor_api_client.py     # External API client unit tests
├── main.py                                    # CLI pipeline runner
├── pytest.ini                                 # Pytest root pythonpath configuration
├── .env.example                               # Safe environment variable template
├── .gitignore                                 # Excludes .env, virtual envs, caches & scratch artifacts
├── requirements.txt                           # Project runtime & test dependencies
└── README.md