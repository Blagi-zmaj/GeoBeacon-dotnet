# Local PostgreSQL and PostGIS

From the repository root, copy `.env.example` to `.env`, set local passwords, and start Docker Desktop. The example uses host ports 5433 and 8081 so the stack can run alongside an existing GeoBeacon instance on ports 5432 and 8080.

```powershell
Copy-Item .env.example .env
docker compose config --quiet
docker compose up -d --build --wait
docker compose logs db
```

On a new PostgreSQL data volume, the image creates `POSTGRES_DB` and `docker/init.sql` creates a separate database named `<POSTGRES_DB>_test`. Both databases load PostGIS, H3, and H3/PostGIS and execute the same `incidents-schema.sql` bootstrap. The health check waits for both databases to accept TCP connections and return a query against their `incidents` tables. The test database starts without development incident records. Both databases share the local PostgreSQL instance and its administrator, so future integration tests must explicitly select and verify the test database before any destructive cleanup.

To inspect both databases with the example names and user:

```powershell
docker compose exec -T db psql -U postgres -d geobeaconDB -c '\dt' -c '\dx'
docker compose exec -T db psql -U postgres -d geobeaconDB_test -c '\dt' -c '\dx'
```

Use the actual configured user and database names if they differ. Choose a development database name of at most 58 bytes in UTF-8 so PostgreSQL's 63-byte identifier limit leaves room for `_test`. Reserve the `_test` suffix for the test database. The database server listens on port 5432 inside the container. Applications on the host use `127.0.0.1` and the configured `POSTGRES_PORT`. pgAdmin is also exposed only on the local host.

The official entrypoint executes bootstrap files only when PostgreSQL initializes a new data directory. An existing volume may lack the test database or have an outdated schema. Inspect it first. If a local bootstrap needs to be repeated, verify the database names and credentials first. Run this command against the development database only when any existing `incidents` tables already have their expected indexes, or are empty:

```powershell
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d geobeaconDB -f /docker-entrypoint-initdb.d/init.sql
```

The bootstrap creates missing objects. `CREATE TABLE IF NOT EXISTS` does not upgrade existing tables. Future schema changes require versioned migrations with a rollback, and missing indexes on populated tables require concurrent index creation outside a transaction. Keep the existing volume when restarting the stack.
