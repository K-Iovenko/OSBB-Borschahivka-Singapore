-- US3: registration, proxy replacement, quorum, open first item
-- Owner: Person 3
-- Status: Done
-- INPUT: meeting 1, session 1, flat 1, person 1 (Марина) 
-- Марина, кв. 1, збори 1, сесія 1 block A OWNER
-- BLOCK A NEW (Марина)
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

-- BLOCK A ALREADY IN TABLE (Таня)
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


-- Ваня, кв. 2, збори 1, сесія 1, block B  PROXY
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id)
SELECT 1, 12, 4, 1, 'proxy', now(), 'active', p.proxy_id
from proxies as p
WHERE p.meeting_no = 1 AND p.apartment_no = 12 AND p.proxy_person_id = 4 AND p.status = 'confirmed'
  and not exists (select 1 from registrations 
              where meeting_no = 1 AND apartment_no = 12 AND status = 'active')
  AND NOT EXISTS (SELECT 1 FROM registrations 
              where meeting_no = 1 AND status ='active' and person_id = 4 and role  = 'proxy')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'cancelled')
  and not exists (select 1 from meetings 
              where meeting_no = 1 and status = 'finished')
RETURNING meeting_no, apartment_no, person_id, session_id, role, proxy_id;


BEGIN;
-- 1) only if meetings are planned: anulle active proxy for this apartment
UPDATE registrations SET status = 'annulled'
WHERE meeting_no = 1 AND apartment_no = 12 AND role = 'proxy' AND status = 'active'
  AND EXISTS (SELECT 1 FROM meetings WHERE meeting_no = 1 AND status = 'planned')
  and exists (select 1 from eligible_voters where meeting_no = 1 and apartment_no = 12 and person_id = 3)
RETURNING person_id;

-- 2) Insert owner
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

-- meeting starts
BEGIN;
-- Flats overall in eligible voters and number of registered
SELECT count(DISTINCT apartment_no) AS in_snapshot FROM eligible_voters WHERE meeting_no = 1;
SELECT count(DISTINCT apartment_no) AS registered FROM registrations WHERE meeting_no = 1 AND status = 'active';
-- if >= 50%: meetings in_progress and question 1 open 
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