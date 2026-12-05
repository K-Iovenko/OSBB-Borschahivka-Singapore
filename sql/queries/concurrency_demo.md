# Concurrency: correction (T1) vs closing (T2)

Owner: Person 4

Demo subject: Agenda item 4.2 with `status = 'open'`

Initial votes: `1 for`, `1 against`, `1 abstain`

Expected results: 
* Case 1: `decision = 'rejected'` (1:2:0 ratio)
* Case 2: `decision = 'postponed'` (1:1:1 ratio)

## Case 1: T1 Starts First (Vote Correction Completes Before Closing)

| Step | T1 (US5: Petro changes vote) | T2 (US6: Secretary closes item) | Observer (3rd session) |
| --- | --- | --- | --- |
| 1 | `BEGIN;` | - | `SELECT status FROM agenda_items WHERE meeting_no = 4 AND item_no = 2;` - `'open'`; `SELECT choice, status FROM votes WHERE meeting_no = 4 AND item_no = 2 AND apartment_no = 12;` - `'abstain'`, `'active'` |
| 2 | `SELECT status FROM agenda_items WHERE meeting_no = 4 AND item_no = 2 FOR UPDATE;` - returns `'open'`, acquires row-level lock on `(4, 2)` | - | Row `(4, 2)` is locked by T1; a regular `SELECT` still reads `'open'` |
| 3 | - | `BEGIN;` | - |
| 4 | - | `SELECT status FROM agenda_items WHERE meeting_no = 4 AND item_no = 2 FOR UPDATE;` - starts waiting for unlock on `(4, 2)` | `SELECT pid, wait_event_type, wait_event, state FROM pg_stat_activity WHERE wait_event_type = 'Lock';` - shows T2 waits on `Lock / transactionid` |
| 5 | `UPDATE votes SET status = 'annulled' WHERE meeting_no = 4 AND item_no = 2 AND apartment_no = 12 AND person_id = 3 AND status = 'active';` | <img src="https://upload.wikimedia.org/wikipedia/commons/b/b9/Youtube_loading_symbol_1_%28wobbly%29.gif?utm_source=commons.wikimedia.org&utm_campaign=index&utm_content=original" width="24" height="24" alt="Loading" /> | `SELECT choice, status FROM votes WHERE meeting_no = 4 AND item_no = 2 AND apartment_no = 12;` - still sees `'abstain'`, `'active'` (T1 has not committed yet) |
| 6 | `INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status) VALUES (2, 4, 3, 12, 'against', now(), 'active');` | <img src="https://upload.wikimedia.org/wikipedia/commons/b/b9/Youtube_loading_symbol_1_%28wobbly%29.gif?utm_source=commons.wikimedia.org&utm_campaign=index&utm_content=original" width="24" height="24" alt="Loading" /> | Still sees only the old `'abstain'`, `'active'` vote |
| 7 | `COMMIT;` - releases lock on `(4, 2)` | Immediately unblocks, reads `status = 'open'`, and acquires its own `FOR UPDATE` lock | `SELECT choice, status FROM votes WHERE meeting_no = 4 AND item_no = 2 AND apartment_no = 12;` - sees 2 rows: `'abstain'` (`'annulled'`) and `'against'` (`'active'`) |
| 8 | - | Tallies `active` votes (`1 for`, `2 against`, `0 abstain`) and executes `UPDATE agenda_items SET status = 'closed', votes_for = 1, votes_against = 2, votes_abstain = 0, decision = 'rejected', closed_by = 11, closed_at = now() WHERE meeting_no = 4 AND item_no = 2;` | `SELECT status, decision FROM agenda_items WHERE meeting_no = 4 AND item_no = 2;` - still sees `'open'`, `NULL` (T2 has not committed yet) |
| 9 | - | `COMMIT;` | `SELECT status, votes_for, votes_against, votes_abstain, decision FROM agenda_items WHERE meeting_no = 4 AND item_no = 2;` - `'closed'`, `1`, `2`, `0`, `'rejected'` (matches `active` votes in `votes`) |

---

## Case 2: T2 Starts First (Item Closes Before Vote Correction)

| Step | T1 (US5: Petro changes vote) | T2 (US6: Secretary closes item) | Observer (3rd session) |
| --- | --- | --- | --- |
| 1 | - | `BEGIN;` - `SELECT status FROM agenda_items WHERE meeting_no = 4 AND item_no = 2 FOR UPDATE;` - `'open'`, acquires lock | Sees `status = 'open'` |
| 2 | `BEGIN;` - `SELECT status FROM agenda_items WHERE meeting_no = 4 AND item_no = 2 FOR UPDATE;` - starts waiting for unlock | - | `pg_stat_activity` shows T1 waits on `Lock / transactionid` |
| 3 | <img src="https://upload.wikimedia.org/wikipedia/commons/b/b9/Youtube_loading_symbol_1_%28wobbly%29.gif?utm_source=commons.wikimedia.org&utm_campaign=index&utm_content=original" width="24" height="24" alt="Loading" /> | Tallies current active votes (`1 for`, `1 against`, `1 abstain`), updates `agenda_items` (`status = 'closed'`, `decision = 'postponed'`), and executes `COMMIT;` | Sees `status = 'closed'`, `decision = 'postponed'` |
| 4 | Unblocks, re-reads the updated row, sees `status = 'closed'` - correction is rejected, executes `ROLLBACK;` | - | Apartment 12 retains its single `'abstain'` (`'active'`) vote; no discrepancy with the recorded tally in `agenda_items` |