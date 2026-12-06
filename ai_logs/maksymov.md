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
