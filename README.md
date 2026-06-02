# Ticketmaster Data Vault + dbt + Airflow

A small data engineering project that ingests Ticketmaster events into PostgreSQL, models them with dbt (Data Vault + marts), and orchestrates dbt runs with Airflow.

## Quick Start (5 minutes)

1. Create `.env` in repo root:

```bash
TICKETMASTER_API_KEY=your_api_key_here
```

2. Start services:

```bash
docker compose up -d
```

3. Ingest raw Ticketmaster events:

```bash
docker exec -it ticketmaster-app python -m src.ingestion.ticketmaster_ingest
```

4. Build dbt models and run tests:

```bash
docker exec -it ticketmaster-app bash -lc "cd /app/dbt && dbt run --select hub_event sat_event_details dim_events fact_events"
docker exec -it ticketmaster-app bash -lc "cd /app/dbt && dbt test"
```

5. Open Airflow UI and trigger pipeline:

- URL: `http://localhost:8080`
- Username: `admin`
- Password: `admin`
- DAG: `ticketmaster_dbt_pipeline`

6. Quick DB sanity check:

```bash
docker exec -it ticketmaster-postgres psql -U ticketmaster_user -d ticketmaster_db -c "SELECT COUNT(*) FROM raw_events; SELECT COUNT(*) FROM hub_event;"
```

---

## What this project does

- Fetches Ticketmaster event data from the Discovery API.
- Upserts raw event JSON into `public.raw_events` in PostgreSQL.
- Builds dbt models:
  - Vault hub/satellite (for event entities + descriptive attributes)
  - Marts (dimension/fact)
- Orchestrates dbt tasks with Airflow DAG `ticketmaster_dbt_pipeline`.

---

## Project structure

```text
ticketmaster-data-vault-dbt/
├── docker-compose.yml
├── Dockerfile
├── requirements.txt
├── dags/
│   └── ticketmaster_dbt_pipeline.py
├── dbt/
│   ├── dbt_project.yml
│   └── models/
├── src/
│   ├── ingestion/
│   │   ├── ticketmaster_ingest.py
│   │   └── postgres_loader.py
│   └── utils/
│       └── db.py
└── .dbt/
    └── profiles.yml
```

---

## Architecture at a glance

1. **Ingestion (`src/ingestion/ticketmaster_ingest.py`)**
   - Calls Ticketmaster API page by page.
   - Extracts `events` from `_embedded.events`.
   - Calls `upsert_events(events)`.

2. **Raw load (`src/ingestion/postgres_loader.py`)**
   - Upserts each event into `raw_events` using `id` as primary key.
   - If event already exists, updates `raw_json` and `ingested_at`.

3. **dbt modeling (`dbt/models`)**
   - `hub_event`: distinct event identifiers.
   - `sat_event_details`: incremental descriptive changes (hashdiff-based).
   - `dim_events`, `fact_events`: analytic marts.

4. **Orchestration (`dags/ticketmaster_dbt_pipeline.py`)**
   - Runs dbt tasks in order:
     1. `hub_event`
     2. `sat_event_details`
     3. `dim_events` + `fact_events`
     4. tests

---

## Prerequisites

- Docker + Docker Compose
- Ticketmaster API key

Create a local `.env` file in repo root:

```bash
TICKETMASTER_API_KEY=your_api_key_here
```

---

## Start services

```bash
docker compose up -d
```

Services:
- `ticketmaster-postgres` on `localhost:5432`
- `ticketmaster-app`
- `airflow` on `http://localhost:8080`

Airflow default user (created at startup):
- username: `admin`
- password: `admin`

---

## Run ingestion (load raw events)

Run from the app container:

```bash
docker exec -it ticketmaster-app python -m src.ingestion.ticketmaster_ingest
```

Expected behavior:
- Fetches paginated events from Ticketmaster.
- Inserts/updates rows in `public.raw_events` by event `id`.

---

## Run dbt manually

Inside app container:

```bash
docker exec -it ticketmaster-app bash -lc "cd /app/dbt && dbt run --select hub_event sat_event_details dim_events fact_events"
```

Run tests:

```bash
docker exec -it ticketmaster-app bash -lc "cd /app/dbt && dbt test"
```

---

## Run via Airflow DAG

DAG id: `ticketmaster_dbt_pipeline`

Open Airflow UI and trigger DAG manually, or use CLI:

```bash
docker exec -it airflow airflow dags trigger ticketmaster_dbt_pipeline
```

Current DAG commands use:
- dbt project path: `/opt/airflow/dbt`
- dbt executable path added via: `export PATH=$PATH:/home/airflow/.local/bin`

---

## Verify data in PostgreSQL

```bash
docker exec -it ticketmaster-postgres psql -U ticketmaster_user -d ticketmaster_db
```

Then run:

```sql
SELECT COUNT(*) FROM raw_events;
SELECT COUNT(*) FROM hub_event;
SELECT COUNT(*) FROM sat_event_details;
SELECT COUNT(*) FROM dim_events;
SELECT COUNT(*) FROM fact_events;
```

Useful check for SCD-like growth in satellite:

```sql
SELECT COUNT(*) AS event_ids_with_multiple_versions
FROM (
  SELECT event_id
  FROM sat_event_details
  GROUP BY event_id
  HAVING COUNT(*) > 1
) t;
```

---

## Why table counts can be the same

You may see the same count across `raw_events`, `hub_event`, `sat_event_details`, `dim_events`, and `fact_events` when:
- raw has one row per unique event id,
- satellite currently has one version per event (no attribute changes yet),
- marts are built at event grain.

This is expected with stable source data.

---

## Troubleshooting

### 1) Airflow task fails with `cd: /app/dbt: No such file or directory`
Use `/opt/airflow/dbt` in DAG task commands.

### 2) Airflow task fails with `dbt: command not found`
Ensure DAG command exports:

```bash
export PATH=$PATH:/home/airflow/.local/bin
```

and Airflow service installs dbt packages on startup.

### 3) Marts fail with `relation already exists`
Clean stale relations/backups before rerun (example):

```sql
DROP VIEW IF EXISTS public.dim_events CASCADE;
DROP TABLE IF EXISTS public.dim_events CASCADE;
DROP TABLE IF EXISTS public.fact_events__dbt_backup CASCADE;
```

---

## Notes on current implementation

- `requirements.txt` includes both `dbt-core` + `dbt-duckdb`, while this project runs dbt against Postgres.
- Airflow installs `dbt-core==1.11.11` and `dbt-postgres==1.10.0` at container startup.
- dbt profile is stored in `./.dbt/profiles.yml` and mounted into Airflow at `/home/airflow/.dbt`.

---

## Next improvements (optional)

- Add ingestion as an Airflow task before dbt models, so each DAG run refreshes source data first.
- Pin dbt adapter versions consistently across `requirements.txt`, app container, and Airflow.
- Add dbt snapshots or richer satellite historization strategy if needed.
- Add data quality tests on business keys and not-null constraints in marts.

---

## License

No explicit license file is currently included.
