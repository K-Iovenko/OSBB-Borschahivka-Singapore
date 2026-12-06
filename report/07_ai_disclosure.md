# AI disclosure

The full AI logs of all team members, in the order of the user stories. The same files are in `ai_logs/`.

Tools used: Claude (Kyrylo Iovenko, Dmytro Polivko) and Gemini (Andrii Maksymov, Volodymyr Lisnichenko, Tymofii Parfeniuk).


---

# AI log — Andrii Maksymov (Person 1, US1)

**Tool:** Gemini (gemini.google.com), chat in Ukrainian.
**Period:** 2026-12-03 – 2026-12-06.
**Rule I followed:** Gemini generated a SQL skeleton with comments and placeholders following our team conventions (`docs/person3_us3_us4_reference.md`), and I filled in the SQL queries and demo values myself, ran all blocks and refusal tests independently on the database, verified the results, and adjusted the code where needed.

## 1. My scripts — filled in, adjusted and verified by me

| Date | What I asked (original prompt, shortened) | Affected files | What Gemini did | How I checked |
| --- | --- | --- | --- | --- |
| 12-03 | «згенеруй скелет для US1 за нашим зразком US3/US4 (збори + сесії + питання порядку денного)» | `sql/scripts/us1_planning.sql` (steps 1–3) | provided a `BEGIN … COMMIT` skeleton with comments and blanks for guarded `INSERT … SELECT … WHERE EXISTS / NOT EXISTS` and `RETURNING` | filled in the queries for `meeting_no = 5` (`2027-02-24`), sessions `(8, 1)` and `(9, 2)`, and items `5.1` / `5.2`; ran on a clean demo DB in Docker / pgAdmin and checked returned rows (`1`, `2`, `1`, `1`) |
| 12-03 – 12-04 | «додай у скелет перевірки на помилкові кейси US1 (минула дата, дублікат питання)» | `sql/scripts/us1_planning.sql` (steps `4a`, `4b`) | outlined guarded refusal blocks outside `COMMIT` so checks return 0 rows without aborting the script | wrote and tweaked the `WHERE` guards (`meeting_date >= CURRENT_DATE AND voting_start > now()`, `a.item_no = … OR a.title = …`), ran tests independently on the demo DB, verified both `4a` and `4b` return 0 rows and re-running the script does not raise `25P02` |

## 2. Report section

**Files:** `report/01_us1_planning.md`, `report/06_contributions.md` (12-06).

**My part:** I implemented, adjusted, and tested `sql/scripts/us1_planning.sql` (meeting creation, session attachment, agenda item insertion, and negative checks `4a` / `4b`) on the demo database and checked how US1 connects to `01_schema.sql` and US3.

**Gemini's part:** structured and formatted the English report section (`report/01_us1_planning.md`) and contribution summary in the style of the US3–US5 sections based on `us1_planning.sql`, `01_schema.sql`, and `docs/user_stories.md`.

**Clarifications noted while structuring the section:**
- why the "date not in the past" rule belongs in the planning `INSERT` guard (`CURRENT_DATE` / `now()`) rather than a table `CHECK` constraint (historical finished meetings in `02_demo_data.sql` and `03_generator.sql` have past dates);
- how `NOT EXISTS` handles sequential duplicates with 0 rows while `PK` / `UNIQUE (meeting_no, location_id)` constraints protect against concurrent `T1` / `T2` inserts (`23505`);
- that duplicate item wording (`title`) within a meeting is enforced only by `NOT EXISTS` in `us1_planning.sql`, because `01_schema.sql` has no `UNIQUE (meeting_no, title)` constraint.

**My check:** compared every step, rule row, constraint name, and limitation in `report/01_us1_planning.md` against `sql/init/01_schema.sql` and `sql/scripts/us1_planning.sql`.


---

# AI log — Lisnichenko Volodymyr (Person 2, US2)

**Tool:** Gemini (gemini.google.com), one long chat in Ukrainian.

**Period:** 2026-11-16 – 2026-12-05.

**Rule I followed:** Gemini generated SQL skeletons with comments and placeholders following our team conventions (01\_schema.sql, 02\_demo\_data.sql, and the 04\_us5.md report style), explained edge cases in negative tests and date boundaries, and reviewed my queries. I filled in the SQL logic and demo IDs myself, ran all scripts, queries, and rule tests independently on a clean Docker PostgreSQL database, fixed bugs, and verified every output and error code.

## 1\. My schema and scripts — written by me, reviewed by Gemini

|Date|What I asked (original prompt, shortened)|Affected files|What Gemini did|How I checked|
|-|-|-|-|-|
|12-03|«як краще написати перевірку дат володіння і негативні кейси, щоб скрипт не падав, а повертав 0 рядків»|sql/scripts/us2\_proxies\_snapshot.sql |explained the half-open interval (owned\_from <= date AND (owned\_to IS NULL OR owned\_to > date)) and outlined guarded EXISTS / NOT EXISTS blocks for non-owners, representative/grantor limits, self-proxy, late submission, and repeat snapshot|wrote and tested negative cases,confirmed all negative checks return 0 affected rows while #11 and #12 stay confirmed|
|12-04|«вставив скрін.Не розумію чому при прогоні коду в терміналі видає помилку що не так »|sql/scripts/us2\_proxies\_snapshot.sql|fixed a duplicate RETURNING p.\*; syntax error in Block 4|re-ran all code|
|12-02|«згенеруй скелет для US2 ось файл презентації хочу саме як роадмапу»|sql/scripts/us2\_proxies\_snapshot.sql|provided a step-by-step SQL skeleton|-|
|12-02|«поясни, які саме обмеження БД варто покрити негативними тестами»|sql/queries/rules\_tests.sql|explained which rules are enforced by schema|wrote 4 standalone violation tests (proxy\_id = 8, status 'cancelled', duplicate (1, 1, 1), flat 999), ran via psql -v VERBOSITY=verbose, and confirmed exact SQLSTATE codes: 23505, 23514, 23505, 23503|
|12-03|«як краще написати бізнес-запит , щоб не зникали збори без голосів»|sql/queries/queries.sql|gave a LEFT JOIN skeleton using COUNT(...) FILTER (WHERE ...) and explained placing v.status = 'active' in ON plus wrapping the percentage in NULLIF and COALESCE(..., 0.0)|completed the composite join to registrations, ran Q3 on clean demo data, and verified 1 row per meeting: meeting 3 (8 active, 2 proxy, 25.0%), meeting 4 (7 active, 0 proxy, 0.0%), meetings 1–2 (0 / 0.0%)|
|12-05|перевір мій фінальний код US2 і тестів на помилки перед коміт|sql/scripts/us2\_proxies\_snapshot.sql<br />sql/queries/rules\_tests.sql<br />sql/queries/queries.sql|reviewed the SQL files for consistency with 01\_schema.sql and 02\_demo\_data.sql and walked through the guard conditions|re-ran all scripts on a freshly reset database (docker compose down -v \&\& docker compose up -d --wait) and confirmed clean execution|
|12-02|підбери під мої випадки,негативні тести конкретних людей з демо дати |sql/queries/rules\_tests.sql<br />sql/scripts/us2\_proxies\_snapshot.sql|<br />found specific people and cases from certain dates that show the code is working.|-|

## 3\. Report section

**File:** report/02\_us2\_proxies\_snapshot.md, report/06\_contributions.md.

**My part:** I write, adjusted, and verified sql/scripts/us2\_proxies\_snapshot.sql, the Person 2 negative tests in sql/queries/rules\_tests.sql, and Q3 in sql/queries/queries.sql on the clean demo database, checked all returned rows and error codes, and resolved the merge conflict in report/06\_contributions.md when pushing to main.

**Gemini's part:**structured and formatted the English report section (report/02\_us2\_proxies\_snapshot.md) and contribution table entry in the style of the team's report/04\_us5.md based on my SQL files and schema.

**Corrections and clarifications Gemini made during my work:**

* which rules are enforced at the database level (idx\_proxies\_confirmed\_person, proxies\_status\_check, eligible\_voters\_pkey, proxies\_apartment\_no\_fkey) versus guarded WHERE clauses in plain SQL scripts.
* why v.status = 'active' in Q3 belongs inside LEFT JOIN … ON rather than WHERE so planned meetings without votes stay in the output with 0.0%;
* why invalidating obsolete proxies (UPDATE proxies SET status = 'unconfirmed') must run immediately after inserting into eligible\_voters inside the same BEGIN … COMMIT transaction;
* why ownership verification uses a half-open interval (owned\_from <= date AND (owned\_to IS NULL OR owned\_to > date)) so a former owner loses voting rights on the exact day of sale;

**My check:** compared every step, rule row, constraint name, error code, and sample output table in report/02\_us2\_proxies\_snapshot.md and report/06\_contributions.md against sql/init/01\_schema.sql, my SQL scripts, and actual terminal outputs.



---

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


---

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

**File:** `report/04_us5.md` (2026-12-04).

**My part:** I wrote the SQL schema (`01_schema_3.sql`), implemented and executed US5 (`COMMIT`), the `ROLLBACK` failure proof, Q4, and the `T1`/`T2` concurrency scenario on the demo database, verified all outputs and error codes (`23514`, `23505`), and edited the final Markdown file.

**Gemini's part:** drafted the English report section structure and later reviewed my edited version for broken paths, naming inconsistencies, and missing elements.

**Corrections and clarifications Gemini made during my work:**
- DDL syntax fixes in `01_schema_3.sql` (trailing comma in `votes`, duplicate `registrations` in `DROP TABLE`) and constraint design checks;
- why `UPDATE` (`annulled`) must run strictly before `INSERT` (`active`) due to partial UNIQUE `idx_unique_active_vote` (`23505`);
- why `UPDATE votes` must filter by `apartment_no` so multi-flat owners do not annul votes for their other flats;
- why Q4 must join `agenda_items` on the composite key `(meeting_no, item_no)` and filter `HAVING` on `status = 'annulled'`;
- how `READ COMMITTED` + `SELECT ... FOR UPDATE` on `agenda_items` serializes US5 (`T1`) and US6 (`T2`) in both orders.

**My check:** I read through the section, updated file paths and formatting, and verified every rule, error code, and sample output row against my pgAdmin runs and repository scripts. 

---

# AI log - Dmytro Polivko (Person 5, US6, Q2, performance)

**Tool:** Claude (claude.ai, model Claude Opus), one long chat in Ukrainian.

**Period:** 2026-11-17 - 2026-12-06.

**Rule I followed:** I wrote and ran my own SQL. Claude explained the concepts, gave skeletons with blanks (`___`), checked my answers and ran my files on its own test PostgreSQL copy of our repository to find errors. I filled the blanks, ran every block myself in pgAdmin and wrote down my own results. When Claude wrote a file or a text itself, it is listed below as AI-written.

## 1. My scripts - written by me, reviewed by Claude

|Date|What I asked (original prompt, shortened)|Affected files|What Claude did|How I checked|
|-|-|-|-|-|
|12-03|«давай починати», «поясни що означає кожен елемент», «перевір чи нормальна моя частина»|sql/scripts/us6_close_finalize.sql|gave a skeleton with blanks (A1-A11, B1-B2, C1-C2) and explained every line; reviewed my answers: `FOR UPDATE` instead of `BEGIN`, missing quotes around `'active'`, `CASE` must compare vote counts (`c.f`, `c.ag`), not the status, `anulate` is not in our dictionary (`postponed`), `closed_by` needs a person_id (11), missing commas in `SET`, `'open'` (not `'closed'`) in B2, `'finished'` (not `'in_progress'`) in C1; ran my whole file on a clean test DB and found a missing `;` after `COMMIT`, a missing `BEGIN;` before closing 1.2 and that Block C could not work before 1.2 was voted and closed|ran each block in pgAdmin after end_to_end.sql STEP 0-3: 1.1 -> rejected 1/2/0, 1.2 -> postponed 1/1/1, meeting -> finished; ran the file a second time -> every `UPDATE` returned 0 rows (N1-N3)|
|12-04|«що я маю зробити у Q2?»|sql/queries/queries.sql (Q2)|explained what a business query needs (JOIN, aggregation, meaning of one row); gave a skeleton; explained `LEFT JOIN` vs `JOIN`, `count(v.vote_id)` vs `count(*)`, and why `v.status = 'active'` stays in `ON`|ran on demo data: 3 rows (3.1 3/1/0 accepted, 3.2 1/2/1 rejected, 4.1 2/1/1 accepted); the annulled vote of Олег in 3.1 is not counted|
|12-05|«давай ми будемо разом робити у чаті по-кроково»|sql/perf/04_index_experiment.sql|explained what an index is, `EXPLAIN (ANALYZE, BUFFERS)`, Seq Scan vs Bitmap Index Scan, buffers and the cost of an index; suggested two queries after testing them on its copy of the generator data (warned that votes (meeting_no, item_no) duplicates `idx_unique_active_vote`); explained my plans line by line; reviewed my file: duplicated Query 1 block and a missing `EXPLAIN` after the index|I ran every step myself on the generator data and wrote my own numbers into the file: flat 37 ~19-23 ms -> ~1 ms, buffers 734 -> 563, 567 rows before and after, index 600 kB, insert of 10 000 votes ~352 ms -> ~358 ms; meeting 77 ~1.9 ms before and after, buffers 27 -> 15|

## 2. Files and texts written by Claude at my request

|Date|Prompt (shortened)|File / text|How I checked / changed|
|-|-|-|-|
|11-17|«напиши як може виглядати повний user story», «напиши що мені треба написати»|user story 6 (team doc): example draft for open decisions, marked-up edits of my draft|I rewrote it myself; the team decided the open rules (threshold, tie -> postponed, all items must be discussed)|
|11-19|«перекласти мій текст на англійську, максимально проста мова»|English version of user story 6|read it, shortened the concurrency part, fixed typos it pointed out|
|12-03|«перевір чи нормальна моя частина»|corrected full version of us6_close_finalize.sql (added `;`, votes on 1.2 copied from the US4 block, closing 1.2, comments N1–N3)|compared it with my file, fixed the remaining `BEGIN;` myself, ran it on a clean DB, merged as PR #4|

**Other help:** git basics (clone instead of ZIP, own branch, commit, push, pull request, squash and merge), Docker reset (`docker compose down -v`), pgAdmin password.

## 3. Report section

**File:** report/05_performance.md (12-05).

**My part:** I explained in Ukrainian, in my own words, what US6 does, the decision rule, the error cases, Q2 and the index results; ran every query and measured all numbers myself.

**Claude's part:** gave the section skeleton with my numbers in the tables, translated and shortened my explanations into English, and checked the final file.

**My check:** I compared every number in the section with my own pgAdmin runs.

---

**Presentation.** The slides (`report/OSBB_presentation.pptx`) were composed by Claude (claude.ai) at Kyrylo Iovenko's request, using only the texts, data and checked results from our report sections and the diagram from `docs/schema.drawio`; no new facts were added. The team reviewed the slides.
