# ОСББ: meeting and decision record — Databases team project (topic 03)

**Team:** Iovenko Kyrylo, Dmytro Polivko, Tymofii Parfeniuk, Andrii Maksymov, Volodymyr Lisnichenko
**Practical group:** 4
**Database:** PostgreSQL 18 (Docker image `postgres:18`)

## Quick start (Docker)

Requirements: Docker Desktop.

```bash
git clone https://github.com/K-Iovenko/OSBB-Borschahivka-Singapore.git
cd OSBB-Borschahivka-Singapore
docker compose up -d --wait
```

On the **first start** (empty database) PostgreSQL automatically runs every file in `sql/init/` in alphabetical order:
`01_schema.sql` → `02_demo_data.sql` (small demo dataset: meeting 1 with its snapshot ready for registration,
meeting 2 for the snapshot demo — see the header of `02_demo_data.sql`). Check that there were no errors:

```bash
docker compose logs db
```

The end of the log must contain `database system is ready to accept connections` and no `ERROR:` lines.

### Connect

**pgAdmin (included):** open http://127.0.0.1:55441 — the server **OSBB project** is already configured;
database password: `osbb_password`.

**Any other client (DBeaver, Positron, DataGrip):**

| Setting | Value |
| --- | --- |
| Host | `127.0.0.1` |
| Port | `55440` |
| Database | `osbb_db` |
| User | `osbb_user` |
| Password | `osbb_password` |

**psql inside the container:**

```bash
docker exec -it osbb_postgres psql -U osbb_user -d osbb_db
```

Run a project file from psql (the `sql/` folder is mounted at `/project-sql`):

```bash
docker exec -i osbb_postgres psql -U osbb_user -d osbb_db -v ON_ERROR_STOP=1 -f /project-sql/scripts/us3_registration.sql
```

### Port already taken?

Copy `.env.example` to `.env`, change `POSTGRES_PORT` or `PGADMIN_PORT`, and run `docker compose up -d --wait` again.
These are local teaching passwords, not secrets.

### Rebuild the database from scratch

Files in `sql/init/` run **only once**, when the volume is created. After someone changes `01_schema.sql` or
`02_demo_data.sql`, or after tests have changed the data:

```bash
docker compose down -v
docker compose up -d --wait
```

### Stop after work (data is kept)

```bash
docker compose stop
```

## Execution order

1. `sql/init/01_schema.sql` — automatic
2. `sql/init/02_demo_data.sql` — automatic
3. `sql/scripts/`: `us1_planning.sql` → `us2_proxies_snapshot.sql` → `us3_registration.sql` → `us4_vote.sql` →
   `us5_correct_vote.sql` → `us6_close_finalize.sql` (`end_to_end.sql` runs the whole process on the demo data)
4. `sql/queries/`: `rules_tests.sql`, `queries.sql`, `transaction_demo.sql`, `concurrency_demo.md`
5. Performance (run manually, not at start-up): `sql/perf/03_generator.sql`, then the index experiment in `sql/perf/`.
   **The generator empties all tables (TRUNCATE) and replaces the demo data with large data.**
   - pgAdmin: copy the contents of `sql/perf/03_generator.sql` into the Query Tool → **F5** (runs the whole file);
     pgAdmin's *Open File* dialog does not see the project folder (pgAdmin runs in its own container);
   - or terminal: `docker exec -i osbb_postgres psql -U osbb_user -d osbb_db -v ON_ERROR_STOP=1 -f /project-sql/perf/03_generator.sql`;
   - back to the demo data: `docker compose down -v` and `docker compose up -d --wait`.

## Repository layout

```text
├── docker-compose.yml        PostgreSQL 18 + pgAdmin
├── .env.example              ports and local passwords (copy to .env to change)
├── pgadmin/servers.json      pre-configured pgAdmin connection
├── sql/
│   ├── init/                 runs automatically on first start: schema + small demo data
│   ├── scripts/              one file per user story + end-to-end scenario
│   ├── queries/              business queries Q1–Q4, rule-violation tests, transaction, concurrency
│   └── perf/                 large data generator + index experiment (manual)
├── docs/                     team rules and glossary (team_paste.md), user stories, schema, issues
├── report/                   report sections and contribution record
└── ai_logs/                  each member's AI log
```

## Workflow

- One issue per task, assigned to its owner (`docs/issues.md`).
- Work in your own branch (`us5-correction`, …), open a pull request to `main`, at least one teammate reviews.
- Status values and rules are fixed in `docs/team_paste.md` — change them only after agreeing in the team chat.
- Before submission: build the ZIP (README, `sql/`, report PDF, contributions, AI disclosure, presentation) —
  no `.git`, no database data.
