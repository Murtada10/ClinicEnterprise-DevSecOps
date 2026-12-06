\echo '=== 1. MVCC TABLE BLOAT & DEAD-TUPLE ADVISOR ==='
SELECT
    relname AS table_name,
    n_live_tup AS live_rows,
    n_dead_tup AS dead_rows,
    ROUND(100.0 * n_dead_tup / NULLIF(n_live_tup + n_dead_tup, 0), 2) AS dead_pct,
    pg_size_pretty(pg_total_relation_size(relid)) AS total_size,
    CASE
        WHEN n_dead_tup > 5000 AND (100.0 * n_dead_tup / NULLIF(n_live_tup + n_dead_tup, 0)) > 20
            THEN 'ACTION: Schedule REPACK (CONCURRENTLY) or VACUUM ANALYZE'
        ELSE 'OK'
    END AS recommendation
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC
LIMIT 10;

\echo '=== 2. SEQUENTIAL SCAN / MISSING INDEX ADVISOR ==='
SELECT
    relname AS table_name,
    seq_scan,
    idx_scan,
    n_live_tup AS live_rows,
    CASE
        WHEN seq_scan > 50 AND n_live_tup > 10000 AND COALESCE(idx_scan, 0) < seq_scan
            THEN 'ACTION: Inspect pg_stat_statements & add composite index'
        ELSE 'OK'
    END AS recommendation
FROM pg_stat_user_tables
ORDER BY seq_scan DESC
LIMIT 10;

\echo '=== 3. DEBEZIUM LOGICAL REPLICATION SLOT GUARD ==='
SELECT
    slot_name,
    active,
    pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn)) AS wal_lag,
    CASE
        WHEN NOT active THEN 'CRITICAL: Slot inactive - WAL bloat risk!'
        WHEN pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn) > 104857600 THEN 'WARN: WAL lag > 100 MB'
        ELSE 'HEALTHY'
    END AS status
FROM pg_replication_slots;
