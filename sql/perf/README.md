# Performance: large data + index experiment

Owner: Person 5 (US6)

1. Start from a fresh database (`docker compose down -v`, `docker compose up -d --wait`).
2. Run `03_generator.sql` — **it TRUNCATEs all tables** and loads ~150 meetings, ~37.5k snapshot rows,
   ~22.7k registrations, ~82k votes (deterministic, ~3 s).
   - pgAdmin: Query Tool → Open File → `03_generator.sql` → F5;
   - terminal: `docker exec -i osbb_postgres psql -U osbb_user -d osbb_db -v ON_ERROR_STOP=1 -f /project-sql/perf/03_generator.sql`.
3. Index experiment: `EXPLAIN (ANALYZE, BUFFERS)` for 2 important queries before / after the index,
   same parameters, check that results are identical, compare work, size and INSERT cost, write a recommendation.
4. Return to the demo data: `docker compose down -v`, `docker compose up -d --wait`.
