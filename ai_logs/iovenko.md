# AI log — Kyrylo Iovenko (Person 3, US3–US4)

**Tool:** Claude (claude.ai, model Claude Opus), one long chat in Ukrainian.
**Period:** 2026-11-23 – 2026-12-04.
**Rule I followed:** I write my own SQL. Before any skeleton from Claude, I first wrote my own variants of the code;
Claude corrected them and turned the corrected structure into a skeleton with blanks, which I filled in and ran myself.
Claude also gave hints and reviews. When Claude wrote a file itself, it is listed below as AI-written.

## 1. My scripts — written by me, reviewed by Claude

| Date | What I asked (original prompt, shortened) | Affected files | What Claude did | How I checked |
| --- | --- | --- | --- | --- |
| 11-28 … 12-02 | «перевір мій блок A/B/C/D», «окей як мені зараз прогнати все з початку» | `sql/scripts/us3_registration.sql` | reviewed my versions block by block; pointed out wrong flat / person numbers, a missing `;`, a misplaced `RETURNING` and a missing quorum registration | ran every block on a clean demo DB in pgAdmin, compared with the expected table |
| 11-28 … 12-02 | «перевір US4», «голосування не працює, 25P02» | `sql/scripts/us4_vote.sql` | review; explained 25P02 (double quotes `"against"` = column name → aborted transaction) | ran the vote, then the same vote again → 23505 |
| 11-29 | «перевір тести» | `sql/queries/rules_tests.sql` (my 5 tests) | explained PK vs partial UNIQUE and why a test must break only one constraint | each test returns its expected code (23503, 23514, 23505, 23505, 23503) |
| 11-29 | «перевір Q1» | `sql/queries/queries.sql` (Q1) | review of `GROUP BY` / `ORDER BY` | compared with counts by hand on demo data |
| 12-02 … 12-03 | «давай» (skeleton for the scenario) | `sql/scripts/end_to_end.sql` | built a skeleton with comments and blanks (steps 0–6, error cases) around my already written and corrected US3 / US4 blocks | I filled the SQL, ran it step by step, wrote the observed results into the comments |
| 12-03 | quiz «а що якщо реєструватись на скасовані збори?» | `us3_registration.sql`, `end_to_end.sql` | the question revealed a gap: blocks A, B, C did not check the meeting status | I wrote the fix (my own variant: `NOT EXISTS` for `cancelled` and `finished`) and an alternative case → 0 rows |

## 2. Files written by Claude at my request

| Date | Prompt (shortened) | File | How I checked / changed |
| --- | --- | --- | --- |
| 11-23 | «можеш зробити репозиторій?» | repository skeleton (folders, placeholders) | reviewed the structure with the team |
| 12-01 | «зробиш Docker… порт міняй… версію» | `docker-compose.yml`, `.env.example`, `pgadmin/servers.json`, `README.md` | started it on my laptop; fixed pgAdmin login (`.local` e-mail) together with Claude |
| 12-01 | «закинь в ініт міні генератор даних, а в перф — здоровий» | `sql/init/02_demo_data.sql` (first version; later extended by Tymofii) | loaded it, ran all US3/US4 blocks and tests on it |
| 12-02 | «а ресет як в А3?» | `sql/reset.sql` | ran it from the terminal, checked 11 people and 0 registrations |
| 11-30 … 12-03 | team pastes, status and task split | `docs/team_paste.md` (draft), status / plan pastes for the team chat, `docs/person3_us3_us4_reference.md` (deleted later) | edited the names and roles; the reference file was removed because it held an old version of my code |
| 12-06 | «напиши титулку, швидкий гайд як запустити, пояснення кожної таблиці з нашого доксу» | `report/00_overview.md`, `report/README.md` | I gave the domain and scope text; Claude wrote the section from it, the team doc and the schema; checked every table row against `01_schema.sql` |
| 12-06 | «склади повний репорт у пдфі», «виправ дрібні одруки, видали плейсхолдери, збери діскложури в один» | `report/OSBB_report.pdf`, `report/07_ai_disclosure.md` (the five AI logs joined without changes); typo fixes in `report/02_*.md`, `report/04_us5.md`, `ai_logs/lisnichenko.md`, `ai_logs/parfeniuk.md`, `end_to_end.sql` comments | read the PDF page by page; the corrections in the US2 rules table were checked against the schema (CHECK and partial UNIQUE on `proxies`) |

## 3. Report section

**File:** `report/03_process_us3_us4.md` (12-03).

**My part:** I ran all scripts on a clean database, checked the result of every step, and described the whole
process out loud. I also described which rule is protected by the schema and which by the script, and answered
Claude's control questions.

**Claude's part:** it put my descriptions together into a readable section in English.

**Corrections Claude made to my explanation:**
- there is no FK from `registrations` to `eligible_voters`; the snapshot check is only in the script;
- `(meeting_no, apartment_no, person_id)` in `registrations` is the PK, not an FK;
- the partial UNIQUE indexes exist for concurrency, not for faster writes;
- what the FK on `proxy_id` does not check;
- `FOR UPDATE` serialises the work; it is not about deadlocks.

**My check:** I read the section and compared every row of the rules table with the schema and the test results.

## 4. Defence preparation

12-03: a question-and-answer drill with Claude on the model, quorum, locking, atomicity of block C and idempotent
guarded updates. Nothing was written into the repository from it except the meeting-status fix above.
