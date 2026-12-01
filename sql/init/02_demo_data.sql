-- Small demo dataset for all scenarios (loaded automatically on first start)
-- Owner: Person 2 (US2) — draft prepared with AI assistance, to be reviewed by the team (see AI log)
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
    (10, 'Оля');

INSERT INTO apartments (apartment_no) VALUES (1), (3), (5), (7), (12);

-- owned_to = the day the person is NO LONGER the owner (rule: owned_from <= date AND (owned_to IS NULL OR owned_to > date))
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
    (1, 'planned', DATE '2026-03-15', TIMESTAMP '2026-03-15 10:30'),
    (2, 'planned', DATE '2026-04-15', TIMESTAMP '2026-04-15 18:00');

INSERT INTO meeting_sessions (session_id, meeting_no, location_id) VALUES
    (1, 1, 1),
    (2, 1, 2),
    (3, 2, 1);

INSERT INTO agenda_items (meeting_no, item_no, title, status) VALUES
    (1, 1, 'Ремонт даху', 'planned'),
    (1, 2, 'Новий тариф', 'planned'),
    (2, 1, 'Встановити шлагбаум', 'planned');

INSERT INTO proxies (proxy_id, proxy_person_id, grantor_person_id, apartment_no, meeting_no, status) VALUES
    (7, 4, 3,  12, 1, 'confirmed'),    -- Петро → Іван, flat 12
    (8, 4, 10, 5,  1, 'unconfirmed'),  -- Оля → Іван, flat 5 (confirming it must fail: one other flat max)
    (9, 2, 6,  7,  1, 'unconfirmed');  -- Олег → Степан, flat 7 (Олег sold before the meeting)

-- Snapshot of meeting 1, built by the team rule from ownership on the meeting date
INSERT INTO eligible_voters (meeting_no, apartment_no, person_id)
SELECT m.meeting_no, o.apartment_no, o.person_id
FROM meetings AS m
JOIN ownership AS o
  ON o.owned_from <= m.meeting_date
 AND (o.owned_to IS NULL OR o.owned_to > m.meeting_date)
WHERE m.meeting_no = 1;

COMMIT;
