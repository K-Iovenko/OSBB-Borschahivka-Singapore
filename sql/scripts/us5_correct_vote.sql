-- US5: correct a vote (annul old, insert new)
-- Owner: Person 4
-- Status: 2/3 DONE (TODO: concurrent actions)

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

