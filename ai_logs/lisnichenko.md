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

