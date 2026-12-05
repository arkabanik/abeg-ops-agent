#!/bin/bash
set -euo pipefail

: "${POSTGREST_DB_PASSWORD:?POSTGREST_DB_PASSWORD is not set}"

psql -v ON_ERROR_STOP=1 \
    --username "$POSTGRES_USER" \
    --dbname postgres \
    -v pw="$POSTGREST_DB_PASSWORD" <<'EOSQL'

-- Create the roles assumed by PostgREST
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'authenticated'
    ) THEN
        CREATE ROLE authenticated NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'web_anon'
    ) THEN
        CREATE ROLE web_anon NOLOGIN;
    END IF;
END
$$;

-- Create the dedicated PostgREST login role
SELECT format(
    'CREATE ROLE authenticator LOGIN NOINHERIT PASSWORD %L',
    :'pw'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles WHERE rolname = 'authenticator'
) \gexec

-- Keep the password synchronized with the environment variable
SELECT format(
    'ALTER ROLE authenticator PASSWORD %L',
    :'pw'
) \gexec

-- Allow PostgREST to switch to the role specified by the JWT
GRANT authenticated, web_anon TO authenticator;

EOSQL

echo "PostgREST database roles initialized"
