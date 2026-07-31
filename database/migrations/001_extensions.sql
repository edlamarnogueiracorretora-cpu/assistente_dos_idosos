-- ============================================================
-- 001_extensions.sql
-- Extensões PostgreSQL necessárias
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";      -- uuid_generate_v4()
CREATE EXTENSION IF NOT EXISTS "pgcrypto";        -- crypt(), gen_salt()
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements"; -- monitoramento de queries
