-- Business rules: violation tests with expected error codes (one block per person)
-- Owner: Persons 2, 3
-- Status: Person 3 - done Person 2 - todo

-- RULE: vote from unregistered person
-- ENFORCED BY: FK votes (meeting_no, apartment_no, person_id) to registrations
-- EXPECTED: ERROR 23503 (foreign key violation)
-- Guy with id = 4 but no row in registrations
-- when he tries to make a vote system refuses with key violation ERROR
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
VALUES (1, 1, 3, 4, 'for', 'active', now());


-- RULE: wrong voting variant choice
-- ENFORCED BY: CHECK (choice IN ('for', 'against', 'abstain')) in choice in votes
-- EXPECTED ERROR: 23514 (Check violation)
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
VALUES (1, 1, 1, 1, 'yes', 'active', now());

-- RULE: second active vote from the same apartment
-- ENFORCED BY: partial UNIQUE votes (meeting_no, item_no, apartment_no) where status = 'active'
-- EXPECTED ERROR: 23505 (unique violationw)
-- BEFOREHAND: Register Block A OWNER + US4 voice
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
VALUES (1, 1, 1, 1, 'for', 'active', now());

-- RULE: another registration for the same apartment
-- ENFORCED BY: partial UNIQUE registrations (meeting_no, apartment_no) WHERE status = 'active'
-- EXPECTED: ERROR 23505 (unique violation)
-- BEFOREHAND: same OWNER BLOCK A registrations for meeting 1 aparment 1 different person
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
VALUES (1, 1, 2, 1, 'owner', now(), 'active');

-- RULE: a registration must use a session of the same meeting
-- ENFORCED BY: composite FK registrations (meeting_no, session_id) -> meeting_sessions (meeting_no, session_id)
-- EXPECTED: ERROR 23503 (foreign key violation)
-- BEFOREHAND: session 3 exists but belongs to meeting 2
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status) 
VALUES (1, 3, 4, 3, 'owner', now(), 'active');