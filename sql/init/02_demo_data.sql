-- Small demo dataset for all scenarios (loaded automatically on first start)
-- Owner: Person 2 (US2) — draft prepared with AI assistance, to be reviewed by the team (see AI log) + extended with Meeting 3 (finished) and Meeting 4 (in_progress)
-- Status: DRAFT
--
-- Story of the demo (same names as in docs/team_paste.md):
--   Meeting 1 — 15.03.2026, voting starts 10:30, two sessions: yard (session 1) and board room (session 2).
--   Its voting-rights snapshot is ALREADY formed (state: "day of the meeting, before registration"),
--   so registration (US3), voting (US4), correction (US5) and closing (US6) can be shown right away.
--   Meeting 2 — 15.04.2026, one session (session 3), snapshot NOT formed yet: use it to demonstrate US2.
--
--   Flat 1  — co-owners Марина (1) and Степан (2): only the first one to register keeps the flat.
--   Flat 12 — Петро (3); sells to Ніна (5) on 20.03, i.e. AFTER meeting 1 → Петро is in the snapshot.
--             Петро gave a confirmed proxy (№ 7) to his son Іван (4), who owns nothing.
--   Flat 7  — Олег (6) sold to Таня (7) on 10.03, i.e. BEFORE meeting 1 → Таня is in the snapshot, Олег is not.
--             Олег's old proxy (№ 9) to Степан stays 'unconfirmed'.
--   Flat 3  — co-owners Андрій (8) and Олена (9); nobody registers by default (useful for tests).
--   Flat 5  — Оля (10) wants Іван as a proxy too (№ 8, 'unconfirmed'):
--             confirming it must fail — Іван already represents flat 12 (partial UNIQUE → 23505).
--
-- Meetings overview (extended):
--   Meeting 1 (15.03.2026) — planned, snapshot ready (for US3, US4, end-to-end demo)
--   Meeting 2 (15.04.2026) — planned, no snapshot yet (for US2)
--   Meeting 3 (15.02.2026) — finished, closed items, proxy votes & 1 vote correction (for Q1–Q4)
--   Meeting 4 (18.03.2026) — in_progress, item 4.2 is OPEN with active votes (for US5, US6, T1/T2)
--
-- Expected snapshot of meeting 1: flats 1, 3, 5, 7, 12 → 5 flats → quorum needs ≥ 3 registered flats.

BEGIN;

INSERT INTO people (person_id, full_name) VALUES
    (1,  'Марина'),
    (2,  'Степан'),
    (3,  'Петро'),
    (4,  'Іван'),
    (5,  'Ніна'),
    (6,  'Олег'),
    (7,  'Таня'),
    (8,  'Андрій'),
    (9,  'Олена'),
    (10, 'Оля'),
    (11, 'Оксана (секретар)');

INSERT INTO apartments (apartment_no) VALUES (1), (3), (5), (7), (12);

-- owned_to = the day the person is NO LONGER the owner
INSERT INTO ownership (apartment_no, person_id, owned_from, owned_to) VALUES
    (1,  1,  DATE '2020-05-01', NULL),
    (1,  2,  DATE '2020-05-01', NULL),
    (12, 3,  DATE '2015-03-10', DATE '2026-03-20'),
    (12, 5,  DATE '2026-03-20', NULL),
    (7,  6,  DATE '2018-01-01', DATE '2026-03-10'),
    (7,  7,  DATE '2026-03-10', NULL),
    (3,  8,  DATE '2021-09-01', NULL),
    (3,  9,  DATE '2021-09-01', NULL),
    (5,  10, DATE '2019-06-15', NULL);

INSERT INTO locations (location_id, name, address) VALUES
    (1, 'Двір', 'вул. Прикладна, 5 — двір'),
    (2, 'Кімната правління', 'вул. Прикладна, 5 — 1 поверх');

INSERT INTO meetings (meeting_no, status, meeting_date, voting_start) VALUES
    (1, 'planned',     DATE '2026-03-15', TIMESTAMP '2026-03-15 10:30:00'),
    (2, 'planned',     DATE '2026-04-15', TIMESTAMP '2026-04-15 18:00:00'),
    (3, 'finished',    DATE '2026-02-15', TIMESTAMP '2026-02-15 10:30:00'),
    (4, 'in_progress', DATE '2026-03-18', TIMESTAMP '2026-03-18 10:30:00');

INSERT INTO meeting_sessions (session_id, meeting_no, location_id) VALUES
    (1, 1, 1),
    (2, 1, 2),
    (3, 2, 1),
    (4, 3, 1),
    (5, 3, 2),
    (6, 4, 1),
    (7, 4, 2);

INSERT INTO agenda_items (
    meeting_no, item_no, title, status,
    votes_for, votes_against, votes_abstain, decision, closed_by, closed_at
) VALUES
    -- Meeting 1 (planned)
    (1, 1, 'Ремонт даху',                   'planned', NULL, NULL, NULL, NULL,       NULL, NULL),
    (1, 2, 'Новий тариф',                   'planned', NULL, NULL, NULL, NULL,       NULL, NULL),
    -- Meeting 2 (planned)
    (2, 1, 'Встановити шлагбаум',           'planned', NULL, NULL, NULL, NULL,       NULL, NULL),
    -- Meeting 3 (finished)
    (3, 1, 'Затвердження бюджету 2026',     'closed',  3,    1,    0,    'accepted', 11,   TIMESTAMP '2026-02-15 10:45:00'),
    (3, 2, 'Фарбування паркану',            'closed',  1,    2,    1,    'rejected', 11,   TIMESTAMP '2026-02-15 11:00:00'),
    -- Meeting 4 (in_progress: 4.1 closed, 4.2 OPEN for US5/US6/T1-T2, 4.3 planned)
    (4, 1, 'Заміна ліфтового обладнання',   'closed',  2,    1,    1,    'accepted', 11,   TIMESTAMP '2026-03-18 10:45:00'),
    (4, 2, 'Встановлення відеоспостереження','open',   NULL, NULL, NULL, NULL,       NULL, NULL),
    (4, 3, 'Благоустрій двору',             'planned', NULL, NULL, NULL, NULL,       NULL, NULL);

INSERT INTO proxies (proxy_id, proxy_person_id, grantor_person_id, apartment_no, meeting_no, status) VALUES
    -- Meeting 1
    (7,  4, 3,  12, 1, 'confirmed'),    -- Петро → Іван, flat 12
    (8,  4, 10, 5,  1, 'unconfirmed'),  -- Оля → Іван, flat 5 (confirming must fail: 23505)
    (9,  2, 6,  7,  1, 'unconfirmed'),  -- Олег → Степан, flat 7 (Олег sold before meeting 1)
    -- Meeting 3
    (10, 4, 3,  12, 3, 'confirmed');    -- Петро → Іван, flat 12 (used for proxy voting in Q3)

-- Snapshots for meetings 1, 3, 4 (Meeting 2 intentionally left without snapshot for US2)
INSERT INTO eligible_voters (meeting_no, apartment_no, person_id)
SELECT m.meeting_no, o.apartment_no, o.person_id
FROM meetings AS m
JOIN ownership AS o
  ON o.owned_from <= m.meeting_date
 AND (o.owned_to IS NULL OR o.owned_to > m.meeting_date)
WHERE m.meeting_no IN (1, 3, 4);

-- Registrations for Meeting 3 (finished: 4 of 5 flats = 80% turnout)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id) VALUES
    (3, 1,  1,  4, 'owner', TIMESTAMP '2026-02-15 10:05:00', 'active', NULL), -- Марина
    (3, 12, 4,  4, 'proxy', TIMESTAMP '2026-02-15 10:10:00', 'active', 10),   -- Іван (за Петра)
    (3, 7,  6,  5, 'owner', TIMESTAMP '2026-02-15 10:12:00', 'active', NULL), -- Олег (ще власник 15.02)
    (3, 5,  10, 5, 'owner', TIMESTAMP '2026-02-15 10:15:00', 'active', NULL); -- Оля

-- Registrations for Meeting 4 (in_progress: 4 of 5 flats = 80% turnout)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id) VALUES
    (4, 1,  1, 6, 'owner', TIMESTAMP '2026-03-18 10:05:00', 'active', NULL), -- Марина
    (4, 12, 3, 7, 'owner', TIMESTAMP '2026-03-18 10:10:00', 'active', NULL), -- Петро (продає 20.03, тому ще власник)
    (4, 7,  7, 6, 'owner', TIMESTAMP '2026-03-18 10:15:00', 'active', NULL), -- Таня (вже власниця з 10.03)
    (4, 3,  8, 7, 'owner', TIMESTAMP '2026-03-18 10:20:00', 'active', NULL); -- Андрій

-- Votes for Meeting 3 (finished)
INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status) VALUES
    -- Item 3.1 (accepted: 3 for, 1 against, 0 abstain) + 1 correction by Олег for Q4
    (1, 3, 1,  1,  'for',     TIMESTAMP '2026-02-15 10:32:00', 'active'),
    (1, 3, 4,  12, 'for',     TIMESTAMP '2026-02-15 10:33:00', 'active'),
    (1, 3, 6,  7,  'abstain', TIMESTAMP '2026-02-15 10:34:00', 'annulled'), -- старий голос Олега
    (1, 3, 6,  7,  'for',     TIMESTAMP '2026-02-15 10:38:00', 'active'),   -- виправлений голос Олега
    (1, 3, 10, 5,  'against', TIMESTAMP '2026-02-15 10:35:00', 'active'),
    -- Item 3.2 (rejected: 1 for, 2 against, 1 abstain)
    (2, 3, 1,  1,  'against', TIMESTAMP '2026-02-15 10:50:00', 'active'),
    (2, 3, 4,  12, 'against', TIMESTAMP '2026-02-15 10:51:00', 'active'),
    (2, 3, 6,  7,  'for',     TIMESTAMP '2026-02-15 10:52:00', 'active'),
    (2, 3, 10, 5,  'abstain', TIMESTAMP '2026-02-15 10:53:00', 'active');

-- Votes for Meeting 4 (in_progress)
INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status) VALUES
    -- Item 4.1 (closed, accepted: 2 for, 1 against, 1 abstain)
    (1, 4, 1, 1,  'for',     TIMESTAMP '2026-03-18 10:32:00', 'active'),
    (1, 4, 3, 12, 'for',     TIMESTAMP '2026-03-18 10:33:00', 'active'),
    (1, 4, 7, 7,  'against', TIMESTAMP '2026-03-18 10:34:00', 'active'),
    (1, 4, 8, 3,  'abstain', TIMESTAMP '2026-03-18 10:35:00', 'active'),
    -- Item 4.2 (OPEN — ready for US5: Петро can change 'abstain' -> 'for'; Андрій hasn't voted yet)
    (2, 4, 1, 1,  'for',     TIMESTAMP '2026-03-18 10:48:00', 'active'),
    (2, 4, 3, 12, 'abstain', TIMESTAMP '2026-03-18 10:49:00', 'active'),
    (2, 4, 7, 7,  'against', TIMESTAMP '2026-03-18 10:50:00', 'active');

COMMIT;
