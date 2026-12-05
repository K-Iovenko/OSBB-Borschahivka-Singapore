-- End-to-end scenario: one meeting from registration to final result (demo data, meeting 1)
-- Owner: Person 3 (US3, US4, errors); US5 — Person 4; US6 — Person 5
-- Status: done
-- Run on a clean demo DB (reset.sql), block by block in pgAdmin
-- Meeting 1 is prepared by demo data as if US1 + US2 already ran:
--   meeting, 2 sessions, items 1.1 and 1.2, confirmed proxy 7 (Петро → Іван), snapshot of 5 flats.
--   US1 and US2 scripts are shown separately on meeting 2.

-- ===== STEP 0 — starting state (evidence) =====
-- meeting 1 status → planned
-- amount of flats in eligible_voters registered for meeting 1 → 5
-- Meeting 1 registrations → 0
Select status from meetings where meeting_no = 1;
SELECT count(DISTINCT apartment_no) AS in_snapshot FROM eligible_voters WHERE meeting_no = 1;
SELECT count(DISTINCT apartment_no) AS registered FROM registrations WHERE meeting_no = 1 AND status = 'active';
-- ===== STEP 1 — US3 registration =====
-- 1a. Insert BLOCK A (Марина)                 → 1	1	1	1	"owner"
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 1, 1, 1, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 1 AND person_id = 1)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 1 AND status = 'active')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'cancelled')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'finished')
RETURNING meeting_no, apartment_no, person_id, session_id, role;

-- 1b. Insert BLOCK A (Таня)                   → 1	7	7	2	"owner"
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 7, 7, 2, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 7 AND person_id = 7)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 7 AND status = 'active')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'cancelled')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'finished')
RETURNING meeting_no, apartment_no, person_id, session_id, role;
-- 1c. Insert BLOCK B (Іван, proxy 7)          → 1	12	4	1	"proxy"	7
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id)
SELECT 1, 12, 4, 1, 'proxy', now(), 'active', p.proxy_id
from proxies as p
WHERE p.meeting_no = 1 AND p.apartment_no = 12 AND p.proxy_person_id = 4 AND p.status = 'confirmed'
and not exists (select 1 from registrations where meeting_no = 1 AND apartment_no = 12 AND status = 'active')
AND NOT EXISTS (SELECT 1 FROM registrations 
                  where meeting_no = 1 AND status ='active' and person_id = 4 and role  = 'proxy')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'cancelled')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'finished')
RETURNING meeting_no, apartment_no, person_id, session_id, role, proxy_id;
-- 1d. Insert BLOCK C (Петро replaces Івана)    → UPDATE 4 , INSERT 1	12	3	2	"owner"
BEGIN;
UPDATE registrations SET status = 'annulled'
WHERE meeting_no = 1 AND apartment_no = 12 AND role = 'proxy' AND status = 'active'
  AND EXISTS (SELECT 1 FROM meetings WHERE meeting_no = 1 AND status = 'planned')
  and exists (select 1 from eligible_voters where meeting_no = 1 and apartment_no = 12 and person_id = 3)
RETURNING person_id;
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 12, 3, 2, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 12 AND person_id = 3)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 12 AND status = 'active')
      and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'cancelled')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'finished')
RETURNING meeting_no, apartment_no, person_id, session_id, role;
COMMIT;
-- 1e. SELECT all registration to meeting 1 → 4 rows (2 identic flats)
SELECT apartment_no, person_id, role, status FROM registrations WHERE meeting_no = 1;

-- ===== STEP 2 — US3 quorum and start of voting =====
-- Insert BLOCK D → : in_snapshot 5, registered 3, meeting 1 in_progress, item 1.1 open, cancelled → o rows
BEGIN;

SELECT count(DISTINCT apartment_no) AS in_snapshot FROM eligible_voters WHERE meeting_no = 1;
SELECT count(DISTINCT apartment_no) AS registered FROM registrations WHERE meeting_no = 1 AND status = 'active';

UPDATE meetings SET status = 'in_progress' WHERE meeting_no = 1 
    AND status = 'planned' 
    and (select count(DISTINCT apartment_no) from registrations where meeting_no = 1 and status = 'active') * 2 >= (select count(DISTINCT apartment_no) from eligible_voters where meeting_no = 1 ) 
RETURNING meeting_no, status;
UPDATE agenda_items SET status = 'open' 
    WHERE meeting_no = 1 
    AND item_no = 1 
    AND status = 'planned' 
    and exists (select 1 from meetings where meeting_no = 1 and status = 'in_progress')
RETURNING meeting_no, item_no, status;
UPDATE meetings SET status = 'cancelled'
WHERE meeting_no = 1 AND status = 'planned'
  AND (select count(DISTINCT apartment_no) from registrations where meeting_no = 1 and status = 'active') * 2 < (select count(DISTINCT apartment_no) from eligible_voters where meeting_no = 1 ) 
RETURNING meeting_no, status;
COMMIT;
-- ===== STEP 3 — US4 votes on item 1.1 =====
-- 3a. Марина (кв. 1)  'for'      → 17	1	"for"
begin;
select status from agenda_items where meeting_no = 1 and item_no = 1 for update;
insert into votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
select r.meeting_no, 1, r.apartment_no, r.person_id, 'for', 'active', now()
from registrations as r
where r.meeting_no = 1 and r.person_id = 1 and r.status = 'active' and r.apartment_no = 1
    and exists(select 1 from agenda_items as a 
        where a.meeting_no = r.meeting_no AND a.item_no = 1 AND a.status = 'open')
returning vote_id, apartment_no, choice;
commit;
-- 3b. Петро  (кв. 12) "against"  → 18	12	"against"
begin;
select status from agenda_items where meeting_no = 1 and item_no = 1 for update;
insert into votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
select r.meeting_no, 1, r.apartment_no, r.person_id, 'against', 'active', now()
from registrations as r
where r.meeting_no = 1 and r.person_id = 3 and r.status = 'active' and r.apartment_no = 12
    and exists(select 1 from agenda_items as a 
        where a.meeting_no = r.meeting_no AND a.item_no = 1 AND a.status = 'open')
returning vote_id, apartment_no, choice;
commit;
-- 3c. Таня   (кв. 7)  "against"  → 19	7	"against"   (цей голос виправить US5)
begin;
select status from agenda_items where meeting_no = 1 and item_no = 1 for update;
insert into votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
select r.meeting_no, 1, r.apartment_no, r.person_id, 'against', 'active', now()
from registrations as r
where r.meeting_no = 1 and r.person_id = 7 and r.status = 'active' and r.apartment_no = 7
    and exists(select 1 from agenda_items as a 
        where a.meeting_no = r.meeting_no AND a.item_no = 1 AND a.status = 'open')
returning vote_id, apartment_no, choice;
commit;

-- ===== ERROR CASES (run after STEP 3, each block separately) =====
-- Ivan has anulled status as his place was taken by Petro before the voting starte
begin;
select status from agenda_items where meeting_no = 1 and item_no = 1 for update;
insert into votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
select r.meeting_no, 1, r.apartment_no, r.person_id, 'against', 'active', now()
from registrations as r
where r.meeting_no = 1 and r.person_id = 4 and r.status = 'active' and r.apartment_no = 12
    and exists(select 1 from agenda_items as a 
        where a.meeting_no = r.meeting_no AND a.item_no = 1 AND a.status = 'open')
returning vote_id, apartment_no, choice;
commit;
-- Ivan has anulled status as his place was taken by Petro before the voting started


-- 3e Марина (кв. 1)  'for' →  error
begin;
select status from agenda_items where meeting_no = 1 and item_no = 1 for update;
insert into votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
select r.meeting_no, 1, r.apartment_no, r.person_id, 'for', 'active', now()
from registrations as r
where r.meeting_no = 1 and r.person_id = 1 and r.status = 'active' and r.apartment_no = 1
    and exists(select 1 from agenda_items as a 
        where a.meeting_no = r.meeting_no AND a.item_no = 1 AND a.status = 'open')
returning vote_id, apartment_no, choice;
commit;
rollback;
---------------------------------------------
--ERROR:  duplicate key value violates unique constraint "idx_unique_active_vote"
--Key (item_no, meeting_no, apartment_no)=(1, 1, 1) already exists. 

--SQL state: 23505
--Detail: Key (item_no, meeting_no, apartment_no)=(1, 1, 1) already exists.
---------------------------------------------


-- ===== STEP 4 — US5 vote correction (Person 4) =====
-- TODO Person 4: Таня змінює 'against' → 'for' (старий голос annulled, новий active, одна транзакція)
BEGIN;

SELECT status
FROM agenda_items
WHERE meeting_no = 1 AND item_no = 1
FOR UPDATE;

SELECT role, status
FROM registrations
WHERE meeting_no = 1
  AND apartment_no = 7
  AND person_id = 7
  AND status = 'active';

UPDATE votes
SET status = 'annulled'
WHERE meeting_no = 1
  AND item_no = 1
  AND apartment_no = 7
  AND person_id = 7
  AND status = 'active'
  AND choice <> 'for'
RETURNING vote_id, choice;

INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status)
VALUES (1, 1, 7, 7, 'for', now(), 'active')
RETURNING vote_id, apartment_no, choice, status;

COMMIT;
-- ===== STEP 5 — US6 close item, open next, finalize (Person 5) =====

-- TODO Person 5: close 1.1 (рахує лише active голоси → decision), відкрити 1.2,
--                голоси по 1.2 (можна повторно використати STEP 3), закрити 1.2, збори → finished
--Block A - close item 1.1 (ONE transaction)

BEGIN;

--A1. Lock the item row
SELECT status
FROM agenda_items
WHERE meeting_no = 1 AND item_no = 1
FOR UPDATE;


--A2. Evidence: active votes before closing
SELECT choice, count(*) AS votes
FROM votes
WHERE meeting_no = 1 AND item_no = 1 AND status = 'active'
GROUP BY choice;


--A3. Write the result and close the item (only if open and meeting in progress)
UPDATE agenda_items AS a
SET votes_for = c.f,
    votes_against = c.ag,
    votes_abstain = c.ab,
	decision = CASE WHEN c.f > c.ag THEN 'accepted'
		WHEN c.ag > c.f THEN 'rejected'	
		ELSE 'postponed'
		END,
	closed_by = 11,
	closed_at = now(),
	status = 'closed'
FROM (SELECT count(*) FILTER (WHERE choice = 'for') AS f,
             count(*) FILTER (WHERE choice = 'against') AS ag,
             count(*) FILTER (WHERE choice = 'abstain') AS ab
      FROM votes
      WHERE meeting_no = 1 AND item_no = 1 AND status = 'active') AS c
	WHERE a.meeting_no = 1 AND a.item_no = 1
	AND a.status = 'open'
	AND EXISTS (SELECT 1 FROM meetings
			WHERE meeting_no = 1 AND status = 'in_progress')
RETURNING a.item_no, a.status, a.votes_for, a.votes_against, a.votes_abstain, a.decision;

COMMIT;



-- Block B - open the next item
BEGIN;

-- Lock the meeting row: two secretaries must not open two items at once
SELECT status FROM meetings WHERE meeting_no = 1 FOR UPDATE;

UPDATE agenda_items
SET status = 'open'
WHERE meeting_no = 1 AND status = 'planned'
  AND item_no = (SELECT min(item_no)
                 FROM agenda_items
                 WHERE meeting_no = 1 AND status = 'planned')
  AND NOT EXISTS (SELECT 1 FROM agenda_items
                  WHERE meeting_no = 1 AND status = 'open') 
  AND EXISTS (SELECT 1 FROM meetings
              WHERE meeting_no = 1 AND status = 'in_progress')
RETURNING meeting_no, item_no, status;

COMMIT;

-- Votes on item 1.2
-- Марина (кв. 1) 'for'
BEGIN;
SELECT status FROM agenda_items WHERE meeting_no = 1 AND item_no = 2 FOR UPDATE;
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
SELECT r.meeting_no, 2, r.apartment_no, r.person_id, 'for', 'active', now()
FROM registrations AS r
WHERE r.meeting_no = 1 AND r.person_id = 1 AND r.status = 'active' AND r.apartment_no = 1
  AND EXISTS (SELECT 1 FROM agenda_items AS a
              WHERE a.meeting_no = r.meeting_no AND a.item_no = 2 AND a.status = 'open')
RETURNING vote_id, apartment_no, choice;
COMMIT;

-- Петро (кв. 12) 'against'
BEGIN;
SELECT status FROM agenda_items WHERE meeting_no = 1 AND item_no = 2 FOR UPDATE;
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
SELECT r.meeting_no, 2, r.apartment_no, r.person_id, 'against', 'active', now()
FROM registrations AS r
WHERE r.meeting_no = 1 AND r.person_id = 3 AND r.status = 'active' AND r.apartment_no = 12
  AND EXISTS (SELECT 1 FROM agenda_items AS a
              WHERE a.meeting_no = r.meeting_no AND a.item_no = 2 AND a.status = 'open')
RETURNING vote_id, apartment_no, choice;
COMMIT;

-- Таня (кв. 7) 'abstain'
BEGIN;
SELECT status FROM agenda_items WHERE meeting_no = 1 AND item_no = 2 FOR UPDATE;
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
SELECT r.meeting_no, 2, r.apartment_no, r.person_id, 'abstain', 'active', now()
FROM registrations AS r
WHERE r.meeting_no = 1 AND r.person_id = 7 AND r.status = 'active' AND r.apartment_no = 7
  AND EXISTS (SELECT 1 FROM agenda_items AS a
              WHERE a.meeting_no = r.meeting_no AND a.item_no = 2 AND a.status = 'open')
RETURNING vote_id, apartment_no, choice;
COMMIT;



--Block A again - close item 1.2

BEGIN;

SELECT status
FROM agenda_items
WHERE meeting_no = 1 AND item_no = 2
FOR UPDATE;


SELECT choice, count(*) AS votes
FROM votes
WHERE meeting_no = 1 AND item_no = 2 AND status = 'active'
GROUP BY choice;


UPDATE agenda_items AS a
SET votes_for = c.f,
    votes_against = c.ag,
    votes_abstain = c.ab,
	decision = CASE WHEN c.f > c.ag THEN 'accepted'
		WHEN c.ag > c.f THEN 'rejected'	
		ELSE 'postponed'
		END,
	closed_by = 11,
	closed_at = now(),
	status = 'closed'
FROM (SELECT count(*) FILTER (WHERE choice = 'for') AS f,
             count(*) FILTER (WHERE choice = 'against') AS ag,
             count(*) FILTER (WHERE choice = 'abstain') AS ab
      FROM votes
      WHERE meeting_no = 1 AND item_no = 2 AND status = 'active') AS c
	WHERE a.meeting_no = 1 AND a.item_no = 2
	AND a.status = 'open'
	AND EXISTS (SELECT 1 FROM meetings
			WHERE meeting_no = 1 AND status = 'in_progress')
RETURNING a.item_no, a.status, a.votes_for, a.votes_against, a.votes_abstain, a.decision;

COMMIT;



--BLOCK C - finalize the meeting

UPDATE meetings
SET status = 'finished'
WHERE meeting_no = 1 AND status = 'in_progress'
  AND NOT EXISTS (SELECT 1 FROM agenda_items
                  WHERE meeting_no = 1 AND status != 'closed')
RETURNING meeting_no, status;

-- ===== STEP 6 — final result (evidence) =====
-- SELECT meeting 1 questions: item_no, status, votes_for, votes_against, votes_abstain, decision
Select item_no, status, votes_for, votes_against, votes_abstain, decision from agenda_items where meeting_no = 1;
Select status from meetings where meeting_no = 1;
-- SELECT meeting 1 status →  finished
-- 1.1 closed 2/1/0 accepted
-- 1.2 closed 1/1/1 postponed
-- meetings finished

-- Alternative case: only Марина registered→ BLOCK D → meetings are cancelled as quorum is not achieved

-- Alternative case: Insert BLOCK A (Марина) while meetings are cancelled   → zero rows
-- run on a clean database (reset.sql), then reset again
UPDATE meetings SET status = 'cancelled'
where meeting_no = 1;

INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 1, 1, 1, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 1 AND person_id = 1)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 1 AND status = 'active')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'cancelled')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'finished')
RETURNING meeting_no, apartment_no, person_id, session_id, role;

