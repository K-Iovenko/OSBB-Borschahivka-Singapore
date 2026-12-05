-- Index experiment: queries before / after an index
-- Owner: Person 5 (US6)
-- Status: DONE
-- Run on LARGE data only: fresh DB, then sql/perf/03_generator.sql, then this file.

-- Query 2: vote history of one flat (flat 37) 
-- Why important: the secretary checks it when an owner disputes a vote.

-- Before the index
EXPLAIN (ANALYZE, BUFFERS)
SELECT meeting_no, item_no, choice, status, created_at
FROM votes
WHERE apartment_no = 37
ORDER BY created_at, vote_id;
-- Result: Seq Scan on votes, ~19–23 ms, Buffers 734, Rows Removed by Filter 81340.

-- Create the candidate index
CREATE INDEX idx_votes_apartment ON votes (apartment_no);
ANALYZE votes;

-- After the index (same query, same flat 37)
EXPLAIN (ANALYZE, BUFFERS)
SELECT meeting_no, item_no, choice, status, created_at
FROM votes
WHERE apartment_no = 37
ORDER BY created_at, vote_id;
-- Result: Bitmap Index Scan on idx_votes_apartment, ~1 ms, Buffers 563, no rows removed by filter.

-- Same result before and after? (must be 567 rows both times)
SELECT count(*) AS rows, min(created_at) AS first_vote, max(created_at) AS last_vote
FROM votes
WHERE apartment_no = 37;
-- Result: 567 rows.

-- Size: table vs index
SELECT pg_size_pretty(pg_relation_size('votes'))               AS table_size,
       pg_size_pretty(pg_relation_size('idx_votes_apartment')) AS index_size;
-- Result: table 5872 kB, index 600 kB (~10% of the table).

-- INSERT cost: 10 000 votes inside a transaction, then ROLLBACK (data unchanged)
-- Run three statements one by one: BEGIN; -> EXPLAIN … INSERT … -> ROLLBACK;
BEGIN;
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status)
SELECT item_no, meeting_no, person_id, apartment_no, choice, now(), 'annulled'
FROM votes
ORDER BY vote_id
LIMIT 10000;
ROLLBACK;
-- Result (warm runs): without index ~352 ms, with idx_votes_apartment ~358 ms it less than 2% slower

-- Query 1: protocol of one meeting (Q2 for meeting 77) 
-- Why important: the secretary prints the protocol of a meeting.

-- BEFORE: uses the existing partial UNIQUE index idx_unique_active_vote
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.item_no, a.title,
       count(v.vote_id) FILTER (WHERE v.choice = 'for')     AS votes_for,
       count(v.vote_id) FILTER (WHERE v.choice = 'against') AS votes_against,
       count(v.vote_id) FILTER (WHERE v.choice = 'abstain') AS votes_abstain,
       a.decision
FROM agenda_items AS a
LEFT JOIN votes AS v
       ON v.meeting_no = a.meeting_no AND v.item_no = a.item_no AND v.status = 'active'
WHERE a.meeting_no = 77 AND a.status = 'closed'
GROUP BY a.item_no, a.title, a.decision
ORDER BY a.item_no;
-- Result: Bitmap Index Scan on idx_unique_active_vote (6 index searches), ~1.9 ms, Buffers 27

-- Candidate index for this query
CREATE INDEX idx_votes_meeting_item_active ON votes (meeting_no, item_no, choice) WHERE status = 'active';
ANALYZE votes;

-- After: the same query again
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.item_no, a.title,
       count(v.vote_id) FILTER (WHERE v.choice = 'for')     AS votes_for,
       count(v.vote_id) FILTER (WHERE v.choice = 'against') AS votes_against,
       count(v.vote_id) FILTER (WHERE v.choice = 'abstain') AS votes_abstain,
       a.decision
FROM agenda_items AS a
LEFT JOIN votes AS v
       ON v.meeting_no = a.meeting_no AND v.item_no = a.item_no AND v.status = 'active'
WHERE a.meeting_no = 77 AND a.status = 'closed'
GROUP BY a.item_no, a.title, a.decision
ORDER BY a.item_no;
-- Result: Bitmap Index Scan on idx_votes_meeting_item_active (1 index search), ~1.9 ms, Buffers 15

-- Decision: no gain in time -> the index is rejected
DROP INDEX idx_votes_meeting_item_active;


-- Decision and recommendation 
-- Query 2 (vote history of one flat): KEEP idx_votes_apartment.
-- ~20 ms -> ~1 ms (Seq Scan over 82k rows -> Bitmap Index Scan), same 567 rows,
-- size 600 kB (~10% of the table), INSERT of 10 000 votes < 2% slower.
-- Query 1 (protocol of one meeting): Reject idx_votes_meeting_item_active.
-- Already served by the partial UNIQUE idx_unique_active_vote: ~1.9 ms before and after,
-- only Buffers 27 -> 15; would cost 544 kB and slow every vote INSERT.
-- Under load: keep the partial UNIQUE indexes (they enforce rules and speed lookups),
-- add idx_votes_apartment, do not add indexes that duplicate existing ones.
