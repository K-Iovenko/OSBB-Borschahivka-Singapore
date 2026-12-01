-- Business queries Q1-Q4 (Q1 P3, Q2 P5, Q3 P2, Q4 P4)
-- Owner: Persons 2-5
-- Status: TODO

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


