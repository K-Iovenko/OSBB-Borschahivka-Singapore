-- US3: registration, proxy replacement, quorum, open first item
-- Owner: Person 3
-- Status: Done

-- INPUT: meeting 1, session 1, flat 1, person 1 (Марина) 
-- Марина, кв. 1, збори 1, сесія 1 block A OWNER
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 1, 1, 1, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 1 AND person_id = 1)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 1 AND status = 'active')
RETURNING meeting_no, apartment_no, person_id, session_id, role;


-- Ваня, кв. 2, збори 1, сесія 1, block B  PROXY
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id)
SELECT 1, 2, 2, 1, 'proxy', now(), 'active', p.proxy_id
from proxies as p
WHERE p.meeting_no = 1 AND p.apartment_no = 2 AND p.proxy_person_id = 2 AND p.status = 'confirmed'
and not exists (select 1 from registrations where meeting_no = 1 AND apartment_no = 2 AND status = 'active')
AND NOT EXISTS (SELECT 1 FROM registrations 
                  where meeting_no = 1 AND status ='active' and person_id = 2 and role  = 'proxy')
RETURNING meeting_no, apartment_no, person_id, session_id, role, proxy_id;


BEGIN;
-- 1) лише поки збори planned: анулювати активного proxy за цю квартиру
UPDATE registrations SET status = 'annulled'
WHERE meeting_no = 1 AND apartment_no = 2 AND role = 'proxy' AND status = 'active'
  AND EXISTS (SELECT 1 FROM meetings WHERE meeting_no = 1 AND status = 'planned')
  and exists (select 1 from eligible_voters where meeting_no = 1 and apartment_no = 2 and person_id = 1)
RETURNING person_id;
-- 2) потім вставити owner (як блок A)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 2, 1, 1, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 2 AND person_id = 1)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 2 AND status = 'active')
RETURNING meeting_no, apartment_no, person_id, session_id, role;
COMMIT;

-- meeting starts
BEGIN;
-- скільки квартир у знімку і скільки з active реєстрацією
SELECT count(DISTINCT apartment_no) AS in_snapshot FROM eligible_voters WHERE meeting_no = 1;
SELECT count(DISTINCT apartment_no) AS registered FROM registrations WHERE meeting_no = 1 AND status = 'active';
-- якщо ≥ 50%: збори in_progress і питання 1 open (guarded UPDATE, як confirm в A3)
UPDATE meetings SET status = 'in_progress' WHERE meeting_no = 1 
    AND status = 'planned' 
    and (select count(DISTINCT apartment_no) from registrations where meeting_no = 1 and status = 'active') * 2 >= (select count(DISTINCT apartment_no) from eligible_voters where meeting_no = 1 ) 
RETURNING meeting_no, status;
UPDATE agenda_items SET status = 'open' 
    WHERE meeting_no = 1 
    AND item_no = 1 
    AND status = 'planned' 
    and exists (select 1 from meetings where meeting_no = 1 and status = 'in_progress');
UPDATE meetings SET status = 'cancelled'
RETURNING meeting_no, item_no, status;
WHERE meeting_no = 1 AND status = 'planned'
  AND (select count(DISTINCT apartment_no) from registrations where meeting_no = 1 and status = 'active') * 2 < (select count(DISTINCT apartment_no) from eligible_voters where meeting_no = 1 ) 
RETURNING meeting_no, status;
COMMIT;