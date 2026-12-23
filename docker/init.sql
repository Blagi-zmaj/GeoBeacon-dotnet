\set ON_ERROR_STOP on

DO $$
BEGIN
    IF octet_length(current_database()) + octet_length('_test') > 63 THEN
        RAISE EXCEPTION 'Development database name is too long to derive a distinct test database name';
    END IF;
    IF right(current_database(), 5) = '_test' THEN
        RAISE EXCEPTION 'Run database initialization against the development database';
    END IF;
END;
$$;

CREATE EXTENSION IF NOT EXISTS postgis CASCADE;
CREATE EXTENSION IF NOT EXISTS h3 CASCADE;
CREATE EXTENSION IF NOT EXISTS h3_postgis CASCADE;

\i /usr/local/share/geobeacon/incidents-schema.sql

SELECT current_database() || '_test' AS test_database \gset

SELECT format('CREATE DATABASE %I TEMPLATE template_postgis', :'test_database')
WHERE NOT EXISTS (
  SELECT 1
  FROM pg_database
  WHERE datname = :'test_database'
) \gexec

\connect :test_database

CREATE EXTENSION IF NOT EXISTS postgis CASCADE;
CREATE EXTENSION IF NOT EXISTS h3 CASCADE;
CREATE EXTENSION IF NOT EXISTS h3_postgis CASCADE;

\i /usr/local/share/geobeacon/incidents-schema.sql
