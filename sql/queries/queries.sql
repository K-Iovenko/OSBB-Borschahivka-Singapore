-- Business queries Q1-Q4 (Q1 P3, Q2 P5, Q3 P2, Q4 P4)
-- Owner: Persons 2-5
-- Status: Q1,Q4 - DONE, Q2,Q3 - TODO

-- Q1. Turnout per meeting
-- One row = one meeting: flats with voting rights, flats registered (active), turnout %
SELECT m.meeting_no, m.meeting_date,
       count(DISTINCT e.apartment_no)  AS eligible_flats,
       count(DISTINCT r.apartment_no)  AS registered_flats,
       round(100.0 * count(DISTINCT r.apartment_no) / count(DISTINCT e.apartment_no), 1) AS quorum_pct
FROM meetings AS m
JOIN eligible_voters AS e ON e.meeting_no = m.meeting_no
LEFT JOIN registrations AS r
       ON r.meeting_no = e.meeting_no AND r.apartment_no = e.apartment_no AND r.status = 'active'
GROUP BY m.meeting_no
ORDER BY m.meeting_no;


-- Q2. Results per agenda item
-- One row = one closed agenda item: meeting, date, title,
-- active votes for / against / abstain (counted from votes), decision
SELECT a.meeting_no, m.meeting_date, a.item_no, a.title,
       count(v.vote_id) FILTER (WHERE v.choice = 'for') AS votes_for,
       count(v.vote_id) FILTER (WHERE v.choice = 'against') AS votes_against,  
       count(v.vote_id) FILTER (WHERE v.choice = 'abstain') AS votes_abstain,
       a.decision
FROM agenda_items AS a
JOIN meetings AS m
     ON m.meeting_no = a.meeting_no
LEFT JOIN votes AS v
     ON v.meeting_no = a.meeting_no
    AND v.item_no = a.item_no
    AND v.status = 'active'
WHERE a.status = 'closed' 
GROUP BY a.meeting_no, m.meeting_date, a.item_no, a.title, a.decision
ORDER BY a.meeting_no, a.item_no;

-- Q3.Votes via representatives
-- One row = one meeting (meeting_no).
SELECT m.meeting_no,m.meeting_date,m.status AS meeting_status,
	COUNT(v.vote_id) AS total_active_votes,
	COUNT(v.vote_id) FILTER (WHERE r.role = 'proxy') AS proxy_votes,
	COUNT(v.vote_id) FILTER (WHERE r.role = 'owner') AS owner_votes,
	COALESCE(ROUND(100.0 * COUNT(v.vote_id) FILTER (WHERE r.role = 'proxy')/ NULLIF(COUNT(v.vote_id), 0),1),0.0) 
	AS proxy_share_pct
FROM meetings m
LEFT JOIN votes v
	ON v.meeting_no =m.meeting_no
	AND v.status = 'active'
LEFT JOIN registrations r
	ON r.meeting_no = v.meeting_no
	AND r.apartment_no = v.apartment_no
	AND r.person_id = v.person_id
GROUP BY m.meeting_no, m.meeting_date, m.status
ORDER BY m.meeting_no;

-- Q4. Vote history
-- One row = one apartment per agenda item: meeting_no, item_no, agenda title, voter name, number of corrections, choice history (oldest to newest), last changed timestamp

SELECT 
	v.meeting_no,
    v.item_no,
	a.title as agenda,
	p.full_name AS voter_name,
	COUNT(*) FILTER (WHERE v.status = 'annulled') AS corrections_count,
    STRING_AGG(v.choice, ' -> ' ORDER BY v.created_at, v.vote_id) AS choice_history,
    MAX(v.created_at) AS last_changed_at
FROM votes as v
JOIN agenda_items as a 
	ON a.item_no = v.item_no
    AND a.meeting_no = v.meeting_no
JOIN people as p 
	ON p.person_id = v.person_id
GROUP BY 
	v.meeting_no,
    v.item_no,
    a.title,
    v.apartment_no,
	p.person_id
HAVING COUNT(*) FILTER (WHERE v.status = 'active') > 0 
ORDER BY v.meeting_no, v.item_no, v.apartment_no;

