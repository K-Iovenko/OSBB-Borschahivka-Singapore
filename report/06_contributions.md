# Contribution record

| Student | Technical responsibility | Submitted artifact or section | Decision and verification |
| --- | --- | --- | --- |
| Iovenko Kyrylo | US3 registration + quorum, US4 voting; Docker environment and repository; end-to-end scenario | `sql/scripts/us3_registration.sql`, `us4_vote.sql`, `end_to_end.sql` (steps 0–3, assembly of steps 4–5, negative and alternative cases), `sql/queries/rules_tests.sql` (5 tests), Q1 in `queries.sql`, `sql/reset.sql`, `docker-compose.yml`, `report/03_process_us3_us4.md` | Guarded `INSERT … WHERE EXISTS / NOT EXISTS`; annul-then-insert in one transaction; quorum by flats (`count(DISTINCT) * 2 >=`); `FOR UPDATE` on the item row; meeting-status guard on registration. Verified: every block run on a clean demo DB (reset), expected results written in `end_to_end.sql`, rule tests hit 23503 / 23514 / 23505 |
| Dmytro Polivko | | | |
| Tymofii Parfeniuk | | | |
| Andrii Maksymov | | | |
| Volodymyr Lisnichenko | | | |
