-- US5: correct a vote (annul old, insert new)
-- Owner: Person 4
-- Status: 2/3 DONE (TODO: concurrent actions)

--successful vote correction: annul old vote, insert new vote
BEGIN;

SELECT status
FROM agenda_items
WHERE meeting_no = 4 AND item_no = 2
FOR UPDATE;

SELECT role, status
FROM registrations
WHERE meeting_no = 4
	AND apartment_no = 12
	AND person_id = 3
	AND status = 'active';

UPDATE votes
SET status = 'annulled'
WHERE meeting_no = 4
	AND item_no = 2
	AND person_id = 3
	AND status = 'active'
	AND choice <> 'for'
	AND apartment_no = 12
RETURNING vote_id, choice;

INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status)
VALUES (2, 4, 3, 12, 'for', now(), 'active');

COMMIT;

SELECT * FROM votes WHERE person_id = 3


-- attempt of inserting invalid choice value 'obeme', with previous vote status remaining 'active' after rollback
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
	AND person_id = 3



--