# Process: registration, quorum and voting (US3, US4)

Author: Kyrylo Iovenko (Person 3)
Scripts: `sql/scripts/us3_registration.sql`, `sql/scripts/us4_vote.sql`, `sql/scripts/end_to_end.sql` (steps 0–3),
tests: `sql/queries/rules_tests.sql`. All results below are from the demo data (meeting 1, 5 flats in the snapshot).

## 1. What the scripts do

**US3 — registration and start of voting**

| Block | Action | Result on demo data |
| --- | --- | --- |
| A | an owner from the snapshot registers for his flat (Марина, flat 1; Таня, flat 7) | 1 row each |
| B | a proxy registers for a flat using a confirmed power of attorney (Іван, flat 12, `proxy_id` 7) | 1 row |
| C | the owner replaces his proxy while the meeting is `planned`: the proxy row becomes `annulled`, then the owner is inserted — one transaction (Петро replaces Іван) | `UPDATE` 1 row, `INSERT` 1 row |
| D | quorum check: if registered flats × 2 ≥ flats in the snapshot → meeting `in_progress` and item 1 `open`; otherwise → meeting `cancelled` | 3 of 5 → `in_progress`, item 1.1 `open` |

**US4 — casting a vote:** lock the item row (`SELECT … FOR UPDATE`), then insert the vote only for an `active`
registration and an `open` item; `RETURNING` shows the new vote.

All inserts are guarded: `INSERT … SELECT … WHERE EXISTS / NOT EXISTS`. If a rule is not met, the statement
returns 0 rows (a quiet refusal) instead of an error.

## 2. Which rule is protected by whom

| Rule | Database | Script | Evidence |
| --- | --- | --- | --- |
| Only a person from the meeting's snapshot may register as owner | — (no FK to `eligible_voters`) | `EXISTS` in `eligible_voters` (blocks A, C) | not in snapshot → 0 rows |
| Registration only while the meeting is not `cancelled` / `finished` | — | `NOT EXISTS` on `meetings` (blocks A, B, C) | cancelled meeting → 0 rows |
| One active registration per flat per meeting | partial UNIQUE `idx_unique_active_registration` | `NOT EXISTS` active row (A, B, C) | `rules_tests.sql` → 23505 |
| The session belongs to this meeting | composite FK `(session_id, meeting_no)` → `meeting_sessions` | — | `rules_tests.sql` → 23503 |
| Flat, person and proxy exist | FK → `apartments`, `people`, `proxies` | — | 23503 |
| Proxy registration uses a confirmed proxy for this meeting, this flat and this person | FK only checks that the proxy exists | `WHERE` on `proxies` (meeting, flat, `proxy_person_id`, `confirmed`) | wrong / unconfirmed proxy → 0 rows |
| A proxy represents at most one flat | partial UNIQUE `idx_proxies_confirmed_person` (on proxies) | `NOT EXISTS` active proxy registration of this person | — |
| `owner` has no `proxy_id`, `proxy` always has one; role and status only from the glossary | CHECK constraints | — | 23514 |
| Owner may replace the proxy only before the meeting starts | — | `UPDATE … WHERE` meeting `planned` | — |
| Meeting starts only with quorum (≥ 50 % of flats) | — | guarded `UPDATE` with `count(...) * 2 >= count(...)` | 3 / 5 → `in_progress`; 0 / 5 → `cancelled` |
| A vote only from a registered person of this flat | composite FK `(meeting_no, apartment_no, person_id)` → `registrations` | registration must be `active` | annulled Іван → 0 rows |
| Vote only on an existing item, only while it is `open` | FK `(item_no, meeting_no)` → `agenda_items` | `EXISTS` item `open` | — |
| Choice is `for / against / abstain` | CHECK | — | `rules_tests.sql` → 23514 |
| One active vote per flat per item | partial UNIQUE `idx_unique_active_vote` | — | repeated vote → 23505 |

**Why both a script check and a unique index.** The `NOT EXISTS` check handles the normal case with a quiet
refusal. It is not enough under concurrency: under READ COMMITTED two transactions (e.g. co-owners Марина and
Степан) both see no active row and both try to insert. The partial unique index makes the second one wait and
then fail with 23505, so the rule holds even in a race.

**Why `proxy_id` is stored.** It records which power of attorney gives the person the right to represent the
flat. It is taken from `proxies` by the script, not typed by the user, and it is used by the CHECK on `role` and by Q3.

## 3. Transactions and locking

- **Block C** is one transaction: annul the proxy, then insert the owner. In the other order the partial unique
  index would reject the owner (23505); if the insert fails, the annulment is rolled back too.
- **Block D** is one transaction: exactly one of the two meeting updates fires, because their conditions
  (`planned` and ≥ 50 % / < 50 %) exclude each other.
- **US4** starts with `SELECT … FOR UPDATE` on the item row. Voting (US4), correction (US5) and closing (US6)
  lock the same row, so they run one after another. Without the lock a vote could check "item is open", the item
  could be closed and counted, and then the vote would be inserted into a closed item. With the lock the vote
  waits; after the close its `EXISTS (… open)` sees `closed` and inserts 0 rows.

## 4. Negative and alternative cases (from `end_to_end.sql`)

| Case | Result | Protected by |
| --- | --- | --- |
| Annulled proxy Іван tries to vote | 0 rows | script (`status = 'active'`); the FK passes, because his registration row still exists |
| Марина votes on item 1.1 a second time | ERROR 23505 `idx_unique_active_vote` → `ROLLBACK` | database |
| Only one of 5 flats registered | meeting `cancelled` — not an error, the alternative outcome of the quorum rule | script (guarded `UPDATE`) |
| Registration (block A) for a meeting that is already `cancelled` | 0 rows | script (`NOT EXISTS` meeting `cancelled` / `finished`) |

## 5. Limitations

- The primary key of `registrations` is `(meeting_no, apartment_no, person_id)`. An annulled person can never
  register again for the same flat at the same meeting (PK → 23505), even if the flat becomes free.
- The snapshot check is done only by the script; the database itself would accept a registration of any person.
- Input values (meeting, flat, person) are written into the scripts; in a real application they would be parameters.
