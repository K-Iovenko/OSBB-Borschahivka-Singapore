# AI log — Tymofii Parfeniuk (Person 4, US5, Q4)

**Tool:** Gemini (gemini.google.com), one long chat in Ukrainian.

**Period:** 2026-11-16 – 2026-12-05.

**Rule I followed:** I wrote, fixed, and ran the SQL schema (`01_schema.sql`) and my SQL scripts for US5, rollback, and Q4. Gemini provided skeletons with blanks, reviewed my DDL and queries, pointed out syntax and logic bugs, and explained transaction/locking behavior. When Gemini generated diagrams, synthetic data scripts, setup guides, or Markdown drafts directly at my request, they are listed below as AI-written.

## 1. My schema and scripts — written by me, reviewed by Gemini

| Date | What I asked (original prompt, shortened) | Affected files | What Gemini did | How I checked |
| --- | --- | --- | --- | --- |
| 12-01 | schema design & DDL review (expanding to 11 tables, constraints, FKs) | `sql/init/01_schema_3.sql` | reviewed my DDL; discussed architectural decisions (`meeting_sessions`, `eligible_voters` snapshot, surrogate `vote_id`, composite FK to `registrations`, partial UNIQUE indexes); caught syntax bugs (trailing comma in `votes`, duplicate `registrations` in `DROP TABLE`) | fixed the DDL, loaded it into a clean PostgreSQL DB via Docker init, verified all 11 tables, FKs, CHECKs, and partial UNIQUE indexes against demo data and team scripts |
| 12-02 | «переходимо до US5» + submitted my SQL | `sql/scripts/us5_correct_vote.sql` | gave a transaction skeleton with blanks; reviewed my version and caught double quotes (`"active"`, `"annulled"`, `"for"`) instead of single quotes, missing `AND apartment_no = 12` in `UPDATE votes`, and a missing `;` on the final `SELECT` | fixed the errors, ran in pgAdmin on meeting 4, item 4.2 (flat 12, Петро); verified 2 rows (`abstain` `annulled`, `for` `active`) |
| 12-02 | submitted my rollback script with `'obeme'` | `sql/scripts/transaction_demo.sql` | gave a rollback test skeleton; reviewed my code and caught wrong table (`FROM registrations` instead of `FROM votes`), missing `;` before `UPDATE`, and `SELECT` placement before `BEGIN` | fixed and ran step by step in pgAdmin; confirmed `ERROR 23514` (`CHECK`), ran `ROLLBACK`, verified Петро's vote remained `active` |
| 12-02 | «тоді давай рухатись до запиту» + submitted Q4 | `sql/queries/queries.sql` (Q4) | gave a Q4 skeleton; reviewed my query and caught two logic bugs: incomplete join to `agenda_items` (missing `AND a.meeting_no = v.meeting_no`), wrong `HAVING` filter (`'active'` instead of `'annulled'`), and missing `v.apartment_no` in `SELECT` | fixed and ran in pgAdmin on demo data; verified only actual corrections returned (Олег 3.1, Петро 4.2) |
| 12-03 | «тут є моя частина, але в коді треба вибрати потрібні id» | `sql/scripts/end_to_end.sql` (STEP 4) | identified the matching IDs from Person 3's scenario (`meeting_no = 1`, `item_no = 1`, `apartment_no = 7`, `person_id = 7` — Таня changing `'against'` -> `'for'`) | integrated STEP 4 into the shared end-to-end flow |
| 12-04 | final file review («чекни мої файли») | `04_us5.md`, `us5_correct_vote.sql`, `concurrency_demo.md`, `transaction_demo.sql` | caught path typos (`querries`), `Scenario A/B` vs `Case 1/2` mismatch, Cyrillic `С` in heading, missing `transaction_demo.sql` reference, and missing Q4 SQL block | reviewed each item and applied fixes to the files in the repository |

## 2. Files written by Gemini at my request

| Date | Prompt (shortened) | File | How I checked / changed |
| --- | --- | --- | --- |
| 11-17 -- 11-24 | «У нас є така схема( att. person 3 reference scheme) потрібно перенести її в draw.io», «перепиши mermaid» | `docs/schema.drawio` (Mermaid for draw.io) | compared entities, keys, and relationships with `01_schema.sql` and reviewed with the team |
| 12-01 | «Напиши  Large synthetic data generator»  | `03_generator.sql` | ran on clean PostgreSQL DB; verified table row counts, decision distribution (`accepted`/`rejected`/`postponed`), and tally reconciliation query (0 mismatches) |
| 12-01 | «окей, як я можу відредагувати демо дані, щоб і я, і мої колеги могли з нею працювати?» | `sql/init/02_demo_data.sql` (universal extension over Person 3's base) | kept Meetings 1–2 intact, added Meeting 3 (`finished`) and Meeting 4 (`in_progress`); rebuilt DB via `docker compose down -v && docker compose up -d` and tested US5/Q4 on it |
| 12-01 | «як реалізувати Docker для команди… запиши в md» + pgAdmin & `\i` launch | `docker_setup_proposal.md` (team guide, `docker-compose.yml` template) | shared setup guide with teammates; connected via pgAdmin and tested running scripts via Docker/psql |
| 12-02 | «розписати concurrency тест в форматі Step / T1 / T2 / Observer… запиши в md англійською» | `sql/queries/concurrency_demo.md` | verified row locking and unblock behavior across pgAdmin Query Tool sessions; customized formatting (loading spinner GIFs, headings) |

## 3. Report section

**File:** `report/04_us5.md` ([date]).

**My part:** I wrote the SQL schema (`01_schema_3.sql`), implemented and executed US5 (`COMMIT`), the `ROLLBACK` failure proof, Q4, and the `T1`/`T2` concurrency scenario on the demo database, verified all outputs and error codes (`23514`, `23505`), provided Person 3's section as a format reference, and edited the final Markdown file.

**Gemini's part:** drafted the English report section matching Person 3's structure and later reviewed my edited version for broken paths, naming inconsistencies, and missing elements.

**Corrections and clarifications Gemini made during my work:**
- DDL syntax fixes in `01_schema_3.sql` (trailing comma in `votes`, duplicate `registrations` in `DROP TABLE`) and constraint design checks;
- why `UPDATE` (`annulled`) must run strictly before `INSERT` (`active`) due to partial UNIQUE `idx_unique_active_vote` (`23505`);
- why `UPDATE votes` must filter by `apartment_no` so multi-flat owners do not annul votes for their other flats;
- why Q4 must join `agenda_items` on the composite key `(meeting_no, item_no)` and filter `HAVING` on `status = 'annulled'`;
- how `READ COMMITTED` + `SELECT ... FOR UPDATE` on `agenda_items` serializes US5 (`T1`) and US6 (`T2`) in both orders.

**My check:** I read through the section, updated file paths and formatting, and verified every rule, error code, and sample output row against my pgAdmin runs and repository scripts.