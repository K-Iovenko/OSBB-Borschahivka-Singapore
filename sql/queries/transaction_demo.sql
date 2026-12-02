-- Transaction: COMMIT and ROLLBACK after error (US5)
-- Owner: Person 4
-- Status: DONE

SELECT vote_id, person_id, status, choice
FROM votes
WHERE meeting_no = 4
	AND item_no = 2
	AND apartment_no = 12
	AND person_id = 3;
	
BEGIN;

SELECT status
FROM agenda_items
WHERE meeting_no = 4 AND item_no = 2
FOR UPDATE;

UPDATE votes
SET status = 'annulled'
WHERE meeting_no = 4
	AND item_no = 2
	AND person_id = 3
	AND status = 'active'
	AND apartment_no = 12
RETURNING vote_id, choice;

INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status)
VALUES (2, 4, 3, 12, 'obeme', now(), 'active');

ROLLBACK;

SELECT vote_id, person_id, status, choice
FROM votes
WHERE meeting_no = 4
	AND item_no = 2
	AND apartment_no = 12
	AND person_id = 3;