# Process: planning a meeting, sessions and agenda (US1)

Author: Andrii Maksymov (Person 1)
Scripts: `sql/scripts/us1_planning.sql`, schema: `sql/init/01_schema.sql`.
All results below are from the demo data (meetings 1–4 exist; `us1_planning.sql` creates meeting 5).

## 1. What the script does

**US1 — creating a planned meeting, attaching sessions and adding agenda items**

| Step | Action | Result on demo data |
| --- | --- | --- |
| 1 | Create a new meeting (`meeting_no = 5`, `2027-02-24`, `10:30`) with `status = 'planned'` if the date/time is not in the past and `meeting_no` is free | `INSERT` 1 row (`5`, `planned`) |
| 2 | Attach polling places (`meeting_sessions`: session 8 at location 1 Двір, session 9 at location 2 Кімната правління) while meeting 5 is `planned` | `INSERT` 2 rows (`(8, 5, 1)`, `(9, 5, 2)`) |
| 3 | Add agenda items one by one with `status = 'planned'` (`5.1` «Утеплення фасаду будинку», `5.2` «Облаштування велопарковки»), checking both `item_no` and `title` | `INSERT` 1 row each, `COMMIT` |
| 4a | Guarded refusal check: create meeting 6 with a past date (`2020-01-01`) | 0 rows (quiet refusal) |
| 4b | Guarded refusal check: add item `5.3` with duplicate wording («Утеплення фасаду будинку») to meeting 5 | 0 rows (quiet refusal) |

All statements use `INSERT … SELECT … WHERE EXISTS / NOT EXISTS` with `RETURNING`. When a precondition or business rule is not satisfied, the statement returns 0 rows instead of raising an error and aborting the script. Vote counters (`votes_for`, `votes_against`, `votes_abstain`), `decision`, `closed_by` and `closed_at` remain `NULL` while an item is `planned`.

## 2. Which rule is protected by whom

| Rule | Database | Script | Evidence |
| --- | --- | --- | --- |
| Meeting date and voting start time are not in the past when planned | `NOT NULL` on `meeting_date`, `voting_start` | `WHERE meeting_date >= CURRENT_DATE AND voting_start > now()` | step `4a` (`2020-01-01`) → 0 rows |
| Each meeting has a unique number | `PRIMARY KEY (meeting_no)` on `meetings` | `NOT EXISTS` on `meetings (meeting_no)` | re-run → 0 rows; concurrent insert → `23505` |
| Meeting and agenda item statuses come only from the glossary (`planned` on creation) | `CHECK` constraints on `meetings.status` and `agenda_items.status` | inserts `'planned'` explicitly | invalid status → `23514` |
| Sessions and agenda items can be added only to an existing `planned` meeting | `FK (meeting_no) → meetings` checks existence only | `EXISTS (SELECT 1 FROM meetings WHERE meeting_no = 5 AND status = 'planned')` | started / finished / cancelled meeting → 0 rows |
| Polling place exists and is attached at most once per meeting | `FK (location_id) → locations`, `PK (session_id, meeting_no)`, `UNIQUE (meeting_no, location_id)` | `EXISTS` in `locations` + `NOT EXISTS` on `(meeting_no, location_id)` | duplicate place → 0 rows (or `23505` in a race) |
| No two agenda items share the same number in one meeting | composite `PRIMARY KEY (item_no, meeting_no)` on `agenda_items` | `NOT EXISTS (… a.item_no = …)` | duplicate number → 0 rows (or `23505` in a race) |
| No duplicate agenda wording within the same meeting | — (no `UNIQUE` on `title`) | `NOT EXISTS (… OR a.title = …)` | step `4b` (`5.3` with title of `5.1`) → 0 rows |
| An agenda item cannot become `open` while the meeting is still `planned` | — | US1 creates items only as `'planned'`; US3 Block D opens item 1 only after quorum sets the meeting to `'in_progress'` | without quorum, meeting becomes `'cancelled'` and items stay `'planned'` |

**Why "not in the past" is checked in the script, not a `CHECK` constraint.** A table `CHECK` referencing `CURRENT_DATE` or `now()` would reject loading historical finished meetings (such as meeting 3 from `2026-02-15` in `02_demo_data.sql` or past meetings in `03_generator.sql`) and would break database dump/restore later. Enforcing `meeting_date >= CURRENT_DATE AND voting_start > now()` in the planning `INSERT` blocks backdated creation while keeping historical records valid.

**Why both `NOT EXISTS` guards and primary / unique keys.** In normal sequential work, `NOT EXISTS` rejects duplicates cleanly with 0 rows and avoids `25P02` (`in_failed_sql_transaction`). Under `READ COMMITTED`, however, two admins (`T1` and `T2`) creating `meeting_no = 5` or item `(5, 1)` at the same moment both see no existing row and proceed to `INSERT`; PostgreSQL's unique index locks on `meetings_pkey`, `meeting_sessions (meeting_no, location_id)` and `agenda_items_pkey` make `T2` wait until `T1` commits and then reject `T2` with `ERROR 23505`.

## 3. Transactions and concurrency

- **Steps 1–3 run in one transaction (`BEGIN … COMMIT`):** the meeting row, its polling sessions (`meeting_sessions`), and its initial agenda items (`agenda_items`) are committed atomically. If any step fails or is rolled back, the database never stores an orphan `planned` meeting without polling sessions or agenda topics.
- **Concurrent planning (`T1` vs `T2`, `READ COMMITTED`):** when creating a new meeting there is no pre-existing row to lock with `SELECT … FOR UPDATE`; duplicate `meeting_no`, `(meeting_no, location_id)` and `(item_no, meeting_no)` races are serialized directly by unique constraints (`23505`).
- **Step 4 runs outside the transaction:** checks `4a` and `4b` verify quiet 0-row refusals on already committed data without rolling back meeting 5.

## 4. Negative and alternative cases (from `us1_planning.sql`)

| Case | Result | Protected by |
| --- | --- | --- |
| Creating meeting 6 with a past date (`2020-01-01 10:00:00`, step `4a`) | 0 rows | script (`meeting_date >= CURRENT_DATE AND voting_start > now()`) |
| Adding item `5.3` with the same title as `5.1` («Утеплення фасаду будинку», step `4b`) | 0 rows | script (`NOT EXISTS` on `a.title` in `meeting_no = 5`) |
| Re-running `us1_planning.sql` on the same database | 0 rows in steps 1–3 (idempotent refusal, no error) | script (`NOT EXISTS` on `meeting_no`, `location_id`, `item_no` / `title`) |
| Two admins concurrently inserting the same `meeting_no` or `(item_no, meeting_no)` | second session waits, then `ERROR 23505` → `ROLLBACK` | database (`PK` on `meetings` and `agenda_items`, `UNIQUE (meeting_no, location_id)`) |

## 5. Limitations

- `agenda_items` has no `UNIQUE (meeting_no, title)` constraint in `01_schema.sql`: duplicate wording is caught by `NOT EXISTS` in the script, so two concurrent transactions inserting the same `title` under different `item_no` values could both succeed under `READ COMMITTED`.
- `meetings` does not have a `CHECK` tying `voting_start::date >= meeting_date`, so consistency between the meeting date and voting start timestamp relies on input validation.
- Identifiers (`meeting_no`, `session_id`, `item_no`) and input values are written as SQL literals in the demo script; in an application they would be passed as bound parameters (or generated sequences where appropriate).
