-- US6: close item, count, decide, open next, finalize meeting
-- Owner: Person 5
-- Status: DONE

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


-- Negative checks
-- N1 Block A for item 1.1 again -> UPDATE returns 0 rows (item already closed)
-- N2. Block C before item 1.2 is closed -> 0 rows, meeting stays in_progress
-- N3. Block B while item 1.2 is already open -> 0 rows (only one open item at a time)
