--US2: Proxies and the Record Date (Snapshot) for Voting Rights
--Owner:Person 2
--Target: Meeting 2 (2026-04-15, status = 'planned', snapshot not yet formed)
-- PART 1. PROXIES (PRIOR TO MEETING 2)
-----------------------------------------------------------------------------------------------------------------------
--1 Block (happy path + two different co-owners of the same flat issue proxies to two different representatives -> both confirmed)
-- A1. Андрій (8,co-owner of flat 3) submits proxy #11 to Іван (4)

INSERT INTO proxies (proxy_id,meeting_no,apartment_no,proxy_person_id,grantor_person_id,status)
SELECT 11,2,3,4,8,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 8 <> 4
RETURNING *;
-- Expected:proxy_id = 11, status = 'unconfirmed'

-- B2. Secretary verifies and confirms proxy #11 on 2026-04-10
UPDATE proxies p
SET status = 'confirmed'
FROM meetings m
WHERE p.proxy_id =11
  AND p.meeting_no =m.meeting_no
  AND p.status ='unconfirmed'
  AND m.status ='planned'
  AND p.grantor_person_id <> p.proxy_person_id
  AND EXISTS (
      SELECT 1
      FROM ownership o
      WHERE o.apartment_no =p.apartment_no
        AND o.person_id =p.grantor_person_id
        AND o.owned_from <= DATE '2026-04-10'
        AND (o.owned_to IS NULL OR o.owned_to >DATE'2026-04-10')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p2
      WHERE p2.meeting_no =p.meeting_no
        AND p2.apartment_no =p.apartment_no
        AND p2.grantor_person_id =p.grantor_person_id
        AND p2.status ='confirmed'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p3
      WHERE p3.meeting_no =p.meeting_no
        AND p3.proxy_person_id =p.proxy_person_id
        AND p3.status ='confirmed'
  )
RETURNING p.*;
-- Expected:proxy_id = 11 -> 'confirmed'

-- C3. Олена (9, second co-owner of flat 3) submits proxy #12 to Оксана (11)
INSERT INTO proxies (proxy_id,meeting_no,apartment_no,proxy_person_id,grantor_person_id,status)
SELECT 12,2,3,11,9,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 9 <> 11
RETURNING *;
-- Expected:proxy_id =12, status ='unconfirmed'

-- D4. Secretary verifies and confirms proxy #12 on 2026-04-10 (Case #4)
UPDATE proxies p
SET status ='confirmed'
FROM meetings m
WHERE p.proxy_id =12
  AND p.meeting_no =m.meeting_no
  AND p.status ='unconfirmed'
  AND m.status ='planned'
  AND p.grantor_person_id <> p.proxy_person_id
  AND EXISTS (
      SELECT 1
      FROM ownership o
      WHERE o.apartment_no =p.apartment_no
        AND o.person_id =p.grantor_person_id
        AND o.owned_from <= DATE '2026-04-10'
        AND (o.owned_to IS NULL OR o.owned_to >DATE '2026-04-10')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p2
      WHERE p2.meeting_no =p.meeting_no
        AND p2.apartment_no =p.apartment_no
        AND p2.grantor_person_id =p.grantor_person_id
        AND p2.status ='confirmed'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p3
      WHERE p3.meeting_no =p.meeting_no
        AND p3.proxy_person_id =p.proxy_person_id
        AND p3.status ='confirmed'
  )
RETURNING p.*;
-- Expected:proxy_id = 12 -> 'confirmed'
-- Both #11 and #12 are valid for flat 3; first representative to register in US3 wins.

--2 Block(owner confirms a proxy BEFORE selling the apartment
--  Петро (3) owns flat 12 until 2026-03-20 (sold to Ніна on 2026-03-20).
--  Verified on 2026-03-15 -> confirmed; after snapshot on 2026-04-15
--  it will be downgraded back to 'unconfirmed'.)

-- A2. Петро (3, flat 12) submits proxy #13 to Степан (2, co-owner of flat 1)
INSERT INTO proxies (
    proxy_id, meeting_no, apartment_no, proxy_person_id, grantor_person_id, status
)
SELECT 13, 2, 12, 2, 3, 'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 3 <> 2
RETURNING *;
-- Expected:proxy_id = 13, status = 'unconfirmed'

--B2.Secretary verifies and confirms proxy #13 on 2026-03-15 (Петро still owns flat 12)
UPDATE proxies p
SET status ='confirmed'
FROM meetings m
WHERE p.proxy_id =13
  AND p.meeting_no =m.meeting_no
  AND p.status ='unconfirmed'
  AND m.status ='planned'
  AND p.grantor_person_id <> p.proxy_person_id
  AND EXISTS (
      SELECT 1
      FROM ownership o
      WHERE o.apartment_no =p.apartment_no
        AND o.person_id =p.grantor_person_id
        AND o.owned_from <= DATE '2026-03-15'
        AND (o.owned_to IS NULL OR o.owned_to > DATE '2026-03-15')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p2
      WHERE p2.meeting_no =p.meeting_no
        AND p2.apartment_no =p.apartment_no
        AND p2.grantor_person_id =p.grantor_person_id
        AND p2.status ='confirmed'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p3
      WHERE p3.meeting_no =p.meeting_no
        AND p3.proxy_person_id =p.proxy_person_id
        AND p3.status ='confirmed'
  )
RETURNING p.*;
-- Expected:proxy_id = 13 -> 'confirmed'

-- 3 BLOCK. Negative / "What could go wrong"

--A3: Non-owner / tenant (Іван, 4) tries to issue a proxy for flat 12
INSERT INTO proxies (proxy_id,meeting_no,apartment_no,proxy_person_id,grantor_person_id,status)
SELECT 14, 2, 12, 10, 4,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 4 <> 10
RETURNING *;

UPDATE proxies p
SET status ='confirmed'
FROM meetings m
WHERE p.proxy_id =14
  AND p.meeting_no =m.meeting_no
  AND p.status ='unconfirmed'
  AND m.status ='planned'
  AND p.grantor_person_id <> p.proxy_person_id
  AND EXISTS (
      SELECT 1
      FROM ownership o
      WHERE o.apartment_no =p.apartment_no
        AND o.person_id =p.grantor_person_id
        AND o.owned_from <= DATE '2026-04-10'
        AND (o.owned_to IS NULL OR o.owned_to > DATE '2026-04-10')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p2
      WHERE p2.meeting_no =p.meeting_no
        AND p2.apartment_no =p.apartment_no
        AND p2.grantor_person_id =p.grantor_person_id
        AND p2.status ='confirmed'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p3
      WHERE p3.meeting_no =p.meeting_no
        AND p3.proxy_person_id =p.proxy_person_id
        AND p3.status ='confirmed'
  )
RETURNING p.*;
-- Expected: 0 rows updated (Іван is not an owner of flat 12 -> remains 'unconfirmed')

--B3 Representative already holds a confirmed proxy for another flat
-- Оля (10, flat 5) nominates Іван (4), who already represents flat 3 (#11 confirmed)
INSERT INTO proxies (proxy_id,meeting_no,apartment_no, proxy_person_id, grantor_person_id, status
)
SELECT 15,2,5,4,10,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 10 <> 4
RETURNING *;

UPDATE proxies p
SET status ='confirmed'
FROM meetings m
WHERE p.proxy_id =15
  AND p.meeting_no =m.meeting_no
  AND p.status ='unconfirmed'
  AND m.status ='planned'
  AND p.grantor_person_id <> p.proxy_person_id
  AND EXISTS (
      SELECT 1
      FROM ownership o
      WHERE o.apartment_no =p.apartment_no
        AND o.person_id =p.grantor_person_id
        AND o.owned_from <= DATE '2026-04-10'
        AND (o.owned_to IS NULL OR o.owned_to > DATE '2026-04-10')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p2
      WHERE p2.meeting_no =p.meeting_no
        AND p2.apartment_no =p.apartment_no
        AND p2.grantor_person_id =p.grantor_person_id
        AND p2.status ='confirmed'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p3
      WHERE p3.meeting_no =p.meeting_no
        AND p3.proxy_person_id =p.proxy_person_id
        AND p3.status ='confirmed'
  )
RETURNING p.*;
-- Expected: 0 rows updated (Іван already confirmed for flat 3 -> remains 'unconfirmed')

--С3. Same co-owner submits a second proxy for the same flat & meeting
-- Андрій (8, flat 3) already has confirmed proxy #11; submits #16 to Марина (1)
INSERT INTO proxies (proxy_id,meeting_no,apartment_no,proxy_person_id,grantor_person_id,status)
SELECT 16,2,3,1,8,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 8 <> 1
RETURNING *;

UPDATE proxies p
SET status ='confirmed'
FROM meetings m
WHERE p.proxy_id =16
  AND p.meeting_no =m.meeting_no
  AND p.status ='unconfirmed'
  AND m.status ='planned'
  AND p.grantor_person_id <> p.proxy_person_id
  AND EXISTS (
      SELECT 1
      FROM ownership o
      WHERE o.apartment_no =p.apartment_no
        AND o.person_id =p.grantor_person_id
        AND o.owned_from <= DATE '2026-04-10'
        AND (o.owned_to IS NULL OR o.owned_to > DATE '2026-04-10')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p2
      WHERE p2.meeting_no =p.meeting_no
        AND p2.apartment_no =p.apartment_no
        AND p2.grantor_person_id =p.grantor_person_id
        AND p2.status = 'confirmed'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM proxies p3
      WHERE p3.meeting_no = p.meeting_no
        AND p3.proxy_person_id = p.proxy_person_id
        AND p3.status = 'confirmed'
  )
RETURNING p.*;
-- Expected: 0 rows updated (Андрій already has confirmed proxy #11 -> remains 'unconfirmed')

--D3 Principal equals representative (Ніна -> Ніна, flat 12)
INSERT INTO proxies (proxy_id,meeting_no,apartment_no,proxy_person_id,grantor_person_id,status)
SELECT 17,2,12,5,5,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND 5 <> 5
RETURNING *;
-- Expected: 0 rows inserted (self-proxy rejected)

--E3 Proxy submitted after meeting has already commenced (Meeting 4 = 'in_progress')
INSERT INTO proxies (
    proxy_id, meeting_no, apartment_no, proxy_person_id, grantor_person_id, status
)
SELECT 18,4,12,11,5,'unconfirmed'
FROM meetings m
WHERE m.meeting_no =4
  AND m.status ='planned'
  AND 5 <> 11
RETURNING *;
-- Expected: 0 rows inserted (Meeting 4 is 'in_progress', not 'planned')

-- PART 2. SNAPSHOT OF VOTING RIGHTS (DAY OF MEETING 2, BEFORE REGISTRATION)
-----------------------------------------------------------------------------------------------------------------------
-- 4 Block
BEGIN;

-- A4. Generate snapshot only if meeting is 'planned' and no snapshot exists yet
INSERT INTO eligible_voters (meeting_no, apartment_no, person_id)
SELECT m.meeting_no, o.apartment_no, o.person_id
FROM meetings m
JOIN ownership o
  ON o.owned_from <=m.meeting_date
 AND (o.owned_to IS NULL OR o.owned_to > m.meeting_date)
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND NOT EXISTS (
      SELECT 1
      FROM eligible_voters ev
      WHERE ev.meeting_no =m.meeting_no
  )
RETURNING *;
-- Expected: 7 rows (5 apartments)

--B4 Invalidate confirmed proxies whose grantor is no longer an owner on meeting date
UPDATE proxies p
SET status ='unconfirmed'
WHERE p.meeting_no =2
  AND p.status ='confirmed'
  AND NOT EXISTS (
      SELECT 1
      FROM eligible_voters ev
      WHERE ev.meeting_no =p.meeting_no
        AND ev.apartment_no =p.apartment_no
        AND ev.person_id =p.grantor_person_id
  )
RETURNING p.*;
-- Expected: 1 row updated: proxy_id = 13 (Петро -> Степан, flat 12) -> 'unconfirmed'	
-- Proxies #11 and #12 remain 'confirmed'.
COMMIT;

-- 5 Block Attempt to regenerate snapshot for Meeting 2 -> 0 rows
INSERT INTO eligible_voters (meeting_no,apartment_no,person_id)
SELECT m.meeting_no,o.apartment_no,o.person_id
FROM meetings m
JOIN ownership o
  ON o.owned_from <= m.meeting_date
 AND (o.owned_to IS NULL OR o.owned_to > m.meeting_date)
WHERE m.meeting_no =2
  AND m.status ='planned'
  AND NOT EXISTS (
      SELECT 1
      FROM eligible_voters ev
      WHERE ev.meeting_no =m.meeting_no
  )
RETURNING *;
-- Expected: 0 rows inserted (snapshot already exists and is immutable)

--VERIFICATION QUERIES (state after US2 execution on Meeting 2)
-----------------------------------------------------------------------------------------------------------------------
-- 1. Final snapshot for Meeting 2 (expected: 7 owners across 5 flats)
SELECT ev.meeting_no,ev.apartment_no,ev.person_id,pe.full_name
FROM eligible_voters ev
JOIN people pe ON pe.person_id =ev.person_id
WHERE ev.meeting_no =2
ORDER BY ev.apartment_no, ev.person_id;
-- 2. Final proxies for Meeting 2 (expected: #11 and #12 confirmed; #13, #14, #15, #16 unconfirmed)
SELECT p.proxy_id,p.apartment_no,g.full_name AS grantor_name,r.full_name AS proxy_person_name,p.status
FROM proxies p
JOIN people g ON g.person_id =p.grantor_person_id
JOIN people r ON r.person_id =p.proxy_person_id
WHERE p.meeting_no =2
ORDER BY p.proxy_id;