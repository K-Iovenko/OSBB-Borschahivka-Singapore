-- US4: cast a vote
-- Owner: Person 3
-- Status: done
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