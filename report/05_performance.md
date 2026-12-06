# US6, Q2 and performance

Author: Dmytro Polivko (Person 5)
Scripts: `sql/scripts/us6_close_finalize.sql`, `sql/queries/queries.sql` (Q2), `sql/perf/04_index_experiment.sql`.

## 1. US6 — closing an item and finalizing the protocol

The secretary closes each agenda item: the database counts only active votes, records the decision and marks the item 'closed' - after that nobody can vote on it. When all items are closed, the meeting becomes finished, so the protocol is final and does not change later.

| Step | Action | Result on demo data (meeting 1) |
| --- | --- | --- |
| 1 | Lock the item row (`SELECT … FOR UPDATE`) | item 1.1 `open`, row locked |
| 2 | Count only `active` votes (after Таня's correction in US5) | for 2, against 1, abstain 0 |
| 3 | Write counts + decision, `status = 'closed'` (guarded UPDATE, only if `open` and meeting `in_progress`) | 1.1 `closed`, `accepted` |
| 4 | Open the next item (only if no other item is `open`) | 1.2 `open` |
| 5 | Votes on 1.2, close 1.2 | 1/1/1 -> `postponed` |
| 6 | Finalize: meeting → `finished` only if all items are `closed` | meeting 1 `finished` |

**Decision rule:** more "for" than "against" -> accepted; more "against" than "for" -> rejected; equal (also 0 = 0) -> postponed. "Abstain" is shown but does not affect the decision. This is our team's study rule, not a legal requirement.

**Error cases (each returns 0 rows):**
- closing an item that is already closed;
- finalizing the meeting while some item is not closed yet;
- opening a second item while another one is still open.

**Concurrency:** closing (US6) and vote correction (US5) both lock the same item row with SELECT … FOR UPDATE, so the second one waits. If closing is first, the correction sees closed and is refused; otherwise closing counts the new vote.

## 2. Q2 — results per agenda item

**Business question:** What is the result of every closed agenda item?
**One row means:** one closed item — meeting, date, title, number of active "for" / "against" / "abstain" votes (counted from votes) and the decision.

LEFT JOIN with count(v.vote_id) keeps items without votes in the result (with zeros); a plain JOIN would drop them and count(*) would count the empty row as one vote.

Result on demo data:

| meeting | item | title | for | against | abstain | decision |
| --- | --- | --- | --- | --- | --- | --- |
| 3 | 1 | Затвердження бюджету 2026 | 3 | 1 | 0 | accepted |
| 3 | 2 | Фарбування паркану | 1 | 2 | 1 | rejected |
| 4 | 1 | Заміна ліфтового обладнання | 2 | 1 | 1 | accepted |

## 3. Performance: index experiment

**Data:** `sql/perf/03_generator.sql` — 150 meetings, 600 agenda items, ~22.7k registrations, ~82k votes.

### Query A — vote history of one flat (flat 37)

The secretary uses it when an owner disputes a vote: it shows every vote of the flat, including corrected ones.

| | Before | After `idx_votes_apartment` |
| --- | --- | --- |
| Plan | Seq Scan on votes (81 340 rows removed by filter) | Bitmap Index Scan |
| Buffers | 734 | 563 |
| Execution time | ~19–23 ms | ~1 ms |
| Result | 567 rows | 567 rows (identical) |

Index size: 600 kB (table 5872 kB, ~10%). INSERT of 10 000 votes: ~352 ms without, ~358 ms with (< 2% slower).

Buffers drop only from 734 to 563 because the flat's votes are spread across the whole table (2020–2026), but the database no longer checks 81 340 other rows, so the time falls about 20 times.

### Query B — protocol of one meeting (Q2 for meeting 77)

| | Before | After `idx_votes_meeting_item_active` |
| --- | --- | --- |
| Plan | Bitmap Index Scan on existing `idx_unique_active_vote` | Bitmap Index Scan on new index |
| Buffers | 27 | 15 |
| Execution time | ~1.9 ms | ~1.9 ms |

The query is already served by the existing partial UNIQUE index idx_unique_active_vote; the new index reads fewer pages (27 -> 15) but the time stays ~1.9 ms.

### Recommendation

Keep idx_votes_apartment: about 20 times faster for the flat's history, only 600 kB and < 2% slower inserts. Reject idx_votes_meeting_item_active: it duplicates idx_unique_active_vote and gives no gain. Keep the partial UNIQUE indexes - they enforce the rules and speed up lookups - and do not add indexes that duplicate existing ones.