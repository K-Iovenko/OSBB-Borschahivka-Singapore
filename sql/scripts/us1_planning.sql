-- US1: create meeting, its sessions (places) and agenda items
-- Owner: Person 1 (Andrii Maksymov)
-- Status: DONE

BEGIN;

-- 1. Create a new planned meeting (guarded: date/time not in the past, meeting_no free)
INSERT INTO meetings (meeting_no, status, meeting_date, voting_start)
SELECT 5, 'planned', DATE '2027-02-24', TIMESTAMP '2027-02-24 10:30:00'
WHERE DATE '2027-02-24' >= CURRENT_DATE
  AND TIMESTAMP '2027-02-24 10:30:00' > now()
  AND NOT EXISTS (
      SELECT 1 FROM meetings WHERE meeting_no = 5
  )
RETURNING meeting_no, status, meeting_date, voting_start;

-- 2. Attach sessions / polling locations to meeting 5
--    (guarded: meeting 5 is 'planned', location exists, location not yet attached to this meeting)
INSERT INTO meeting_sessions (session_id, meeting_no, location_id)
SELECT s.session_id, 5, s.location_id
FROM (VALUES (8, 1), (9, 2)) AS s(session_id, location_id)
WHERE EXISTS (
      SELECT 1 FROM meetings WHERE meeting_no = 5 AND status = 'planned'
  )
  AND EXISTS (
      SELECT 1 FROM locations AS l WHERE l.location_id = s.location_id
  )
  AND NOT EXISTS (
      SELECT 1 FROM meeting_sessions AS ms
      WHERE ms.meeting_no = 5 AND ms.location_id = s.location_id
  )
RETURNING session_id, meeting_no, location_id;

-- 3. Add agenda items one by one
--    (guarded: meeting 5 is 'planned', no duplicate item_no or title in this meeting)
INSERT INTO agenda_items (meeting_no, item_no, title, status)
SELECT 5, 1, 'Утеплення фасаду будинку', 'planned'
WHERE EXISTS (
      SELECT 1 FROM meetings WHERE meeting_no = 5 AND status = 'planned'
  )
  AND NOT EXISTS (
      SELECT 1 FROM agenda_items AS a
      WHERE a.meeting_no = 5
        AND (a.item_no = 1 OR a.title = 'Утеплення фасаду будинку')
  )
RETURNING meeting_no, item_no, title, status;

INSERT INTO agenda_items (meeting_no, item_no, title, status)
SELECT 5, 2, 'Облаштування велопарковки', 'planned'
WHERE EXISTS (
      SELECT 1 FROM meetings WHERE meeting_no = 5 AND status = 'planned'
  )
  AND NOT EXISTS (
      SELECT 1 FROM agenda_items AS a
      WHERE a.meeting_no = 5
        AND (a.item_no = 2 OR a.title = 'Облаштування велопарковки')
  )
RETURNING meeting_no, item_no, title, status;

COMMIT;

-- 4. Guarded refusal checks (return 0 rows without aborting script):
-- 4a. Past date -> rejected (0 rows)
INSERT INTO meetings (meeting_no, status, meeting_date, voting_start)
SELECT 6, 'planned', DATE '2020-01-01', TIMESTAMP '2020-01-01 10:00:00'
WHERE DATE '2020-01-01' >= CURRENT_DATE
  AND TIMESTAMP '2020-01-01 10:00:00' > now()
RETURNING meeting_no, status;

-- 4b. Duplicate wording in the same meeting -> rejected (0 rows)
INSERT INTO agenda_items (meeting_no, item_no, title, status)
SELECT 5, 3, 'Утеплення фасаду будинку', 'planned'
WHERE EXISTS (
      SELECT 1 FROM meetings WHERE meeting_no = 5 AND status = 'planned'
  )
  AND NOT EXISTS (
      SELECT 1 FROM agenda_items AS a
      WHERE a.meeting_no = 5
        AND (a.item_no = 3 OR a.title = 'Утеплення фасаду будинку')
  )
RETURNING meeting_no, item_no, title;
