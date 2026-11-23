# ОСББ: meeting and decision record — Databases team project (topic 03)

**Team:** Iovenko Kyrylo, Dmytro Polivko, Tymofii Parfeniuk, Andrii Maksymov, Volodymyr Lisnichenko
**Practical group:** 4
**Database:** PostgreSQL (version: TODO)

## Execution order
1. `sql/01_schema.sql`
2. `sql/02_demo_data.sql`
3. `sql/us1_planning.sql` → `us2_proxies_snapshot.sql` → `us3_registration.sql` → `us4_vote.sql` → `us5_correct_vote.sql` → `us6_close_finalize.sql`
4. `sql/rules_tests.sql`, `sql/queries.sql`, `sql/transaction_demo.sql`
5. Performance: `sql/03_generator.sql`, then `sql/indexes/`

(`sql/end_to_end.sql` runs the whole process on demo data.)

## Repository layout
- `docs/` — team rules and glossary (`team_paste.md`), user stories, schema (`schema.drawio`, `schema.mmd`, `schema.png`)
- `sql/` — all SQL, one file per story / requirement; each file starts with its owner
- `report/` — report sections and contribution record
- `ai_logs/` — each member's AI log

## Workflow
- One issue per task, assigned to its owner.
- Work in your own branch (`us3-registration`, `us5-correction`, …), open a pull request to `main`, at least one teammate reviews.
- Status values and rules are fixed in `docs/team_paste.md` — change them only after agreeing in the team chat.
- Before submission: build the ZIP (README, sql/, report PDF, contributions, AI disclosure, presentation) — no `.git`, no database data, no passwords.
