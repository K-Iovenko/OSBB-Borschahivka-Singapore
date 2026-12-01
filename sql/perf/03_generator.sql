-- Large synthetic data generator (generate_series)
-- Owner: Person 5 (US6)
-- Status: DRAFT
-- Deterministic: produces identical dataset on every run

BEGIN;

TRUNCATE TABLE
    votes,
    registrations,
    proxies,
    eligible_voters,
    agenda_items,
    meeting_sessions,
    ownership,
    meetings,
    apartments,
    people,
    locations
RESTART IDENTITY CASCADE;

-- 1. Локації (5 шт.)
INSERT INTO locations (location_id, name, address) VALUES
    (1, 'Двір біля 1-го під''їзду', 'вул. Соборна, 10 (двір 1)'),
    (2, 'Хол 2-го під''їзду',       'вул. Соборна, 10 (під''їзд 2)'),
    (3, 'Актова зала школи № 42',  'вул. Соборна, 14'),
    (4, 'Укриття будинку',         'вул. Соборна, 10 (підвал)'),
    (5, 'Приміщення правління',    'вул. Соборна, 10, оф. 1');

-- 2. Квартири (200 шт.)
INSERT INTO apartments (apartment_no)
SELECT g
FROM generate_series(1, 200) AS g;

-- 3. Люди (350 шт.: 1..200 основні власники, 201..250 співвласники,
--    251..300 покупці, 301..345 представники, 346..350 секретарі)
INSERT INTO people (person_id, full_name)
SELECT
    g AS person_id,
    (ARRAY[
        'Олександр','Андрій','Максим','Дмитро','Іван','Петро','Степан','Олег','Тарас','Віктор',
        'Марина','Олена','Таня','Ніна','Ірина','Наталія','Анна','Світлана','Катерина','Оксана'
    ])[1 + ((g - 1) % 20)]
    || ' ' ||
    (ARRAY[
        'Коваленко','Бондаренко','Ткаченко','Кравченко','Олійник','Шевченко','Поліщук','Бойко','Мельник','Савченко',
        'Руденко','Мороз','Лисенко','Павленко','Гончаренко','Кузьменко','Марченко','Романенко','Петренко','Василенко'
    ])[1 + (((g - 1) / 20) % 20)]
    || CASE WHEN g > 345 THEN ' (секретар)' ELSE '' END AS full_name
FROM generate_series(1, 350) AS g;

-- 4. Збори (150 шт., кожні 15 днів)
INSERT INTO meetings (meeting_no, status, meeting_date, voting_start)
SELECT
    m AS meeting_no,
    CASE
        WHEN m BETWEEN 1 AND 135   THEN 'finished'
        WHEN m BETWEEN 136 AND 145 THEN 'cancelled'
        WHEN m BETWEEN 146 AND 148 THEN 'in_progress'
        ELSE 'planned'
    END AS status,
    (DATE '2020-12-01' + (m - 1) * 15) AS meeting_date,
    ((DATE '2020-12-01' + (m - 1) * 15) + TIME '10:30:00') AS voting_start
FROM generate_series(1, 150) AS m;

-- 5. Сесії / дільниці зборів (450 шт.: по 3 різні локації на кожні збори)
INSERT INTO meeting_sessions (session_id, meeting_no, location_id)
SELECT
    s AS session_id,
    m.meeting_no,
    1 + ((m.meeting_no + s - 2) % 5) AS location_id
FROM meetings m
CROSS JOIN generate_series(1, 3) AS s;

-- 6. Історія власності (300 записів)
-- Кв. 1..50: співвласність (2 власники)
-- Кв. 51..100: зміна власника в середині періоду (перевірка знімка на дату)
-- Кв. 101..200: один постійний власник
INSERT INTO ownership (apartment_no, person_id, owned_from, owned_to)
SELECT apt, apt, DATE '2018-01-10', NULL::DATE
FROM generate_series(1, 50) AS apt
UNION ALL
SELECT apt, 200 + apt, DATE '2018-06-01', NULL
FROM generate_series(1, 50) AS apt
UNION ALL
SELECT apt, apt, DATE '2018-01-10', DATE '2022-01-01' + ((apt - 51) * 25)
FROM generate_series(51, 100) AS apt
UNION ALL
SELECT apt, 200 + apt, DATE '2022-01-01' + ((apt - 51) * 25), NULL
FROM generate_series(51, 100) AS apt
UNION ALL
SELECT apt, apt, DATE '2019-03-01', NULL
FROM generate_series(101, 200) AS apt;

-- 7. Знімок права голосу (37 500 записів) — строго за правилом дат
INSERT INTO eligible_voters (meeting_no, apartment_no, person_id)
SELECT m.meeting_no, o.apartment_no, o.person_id
FROM meetings m
JOIN ownership o
  ON o.owned_from <= m.meeting_date
 AND (o.owned_to IS NULL OR o.owned_to > m.meeting_date);

-- 8. Довіреності (6 750 записів: 35 confirmed + 10 unconfirmed на кожні збори)
-- Представники 301..335 мають максимум 1 confirmed довіреність на збори
WITH proxy_plan AS (
    SELECT
        ev.meeting_no,
        ev.apartment_no,
        MIN(ev.person_id) AS grantor_person_id,
        CASE
            WHEN ev.apartment_no BETWEEN 1 AND 15    THEN 300 + ev.apartment_no
            WHEN ev.apartment_no BETWEEN 101 AND 120 THEN 315 + (ev.apartment_no - 100)
            WHEN ev.apartment_no BETWEEN 136 AND 145 THEN 335 + (ev.apartment_no - 135)
        END AS proxy_person_id,
        CASE
            WHEN ev.apartment_no BETWEEN 136 AND 145 THEN 'unconfirmed'
            ELSE 'confirmed'
        END AS status
    FROM eligible_voters ev
    WHERE ev.apartment_no BETWEEN 1 AND 15
       OR ev.apartment_no BETWEEN 101 AND 120
       OR ev.apartment_no BETWEEN 136 AND 145
    GROUP BY ev.meeting_no, ev.apartment_no
)
INSERT INTO proxies (proxy_id, proxy_person_id, grantor_person_id, apartment_no, meeting_no, status)
SELECT
    ROW_NUMBER() OVER (ORDER BY meeting_no, apartment_no) AS proxy_id,
    proxy_person_id,
    grantor_person_id,
    apartment_no,
    meeting_no,
    status
FROM proxy_plan;

-- 9. Реєстрації (~22 800 записів)
-- Для cancelled зборів реєструються кв. 1..70 (35% < кворум 50%)
-- Для решти — кв. 1..(130..165) (65%..82.5% >= кворум 50%)
WITH meeting_bounds AS (
    SELECT
        meeting_no,
        status,
        voting_start,
        CASE
            WHEN status = 'cancelled' THEN 70
            ELSE 130 + (meeting_no % 36)
        END AS max_apt
    FROM meetings
),
-- Група A (кв. 1..10): представник зареєструвався, але власник замінив його до voting_start
replaced_proxies AS (
    SELECT
        p.meeting_no,
        p.apartment_no,
        p.proxy_person_id AS person_id,
        1 + ((p.apartment_no + p.meeting_no) % 3) AS session_id,
        'proxy'::VARCHAR(20) AS role,
        mb.voting_start - INTERVAL '25 minutes' AS registered_at,
        'annulled'::VARCHAR(20) AS status,
        p.proxy_id
    FROM proxies p
    JOIN meeting_bounds mb ON mb.meeting_no = p.meeting_no
    WHERE p.status = 'confirmed'
      AND p.apartment_no BETWEEN 1 AND 10
),
replacing_owners AS (
    SELECT
        p.meeting_no,
        p.apartment_no,
        p.grantor_person_id AS person_id,
        1 + ((p.apartment_no + p.meeting_no + 1) % 3) AS session_id,
        'owner'::VARCHAR(20) AS role,
        mb.voting_start - INTERVAL '10 minutes' AS registered_at,
        'active'::VARCHAR(20) AS status,
        NULL::INT AS proxy_id
    FROM proxies p
    JOIN meeting_bounds mb ON mb.meeting_no = p.meeting_no
    WHERE p.status = 'confirmed'
      AND p.apartment_no BETWEEN 1 AND 10
),
-- Група B (кв. 11..15 та 101..120): активні представники за довіреністю
active_proxies AS (
    SELECT
        p.meeting_no,
        p.apartment_no,
        p.proxy_person_id AS person_id,
        1 + ((p.apartment_no + p.meeting_no) % 3) AS session_id,
        'proxy'::VARCHAR(20) AS role,
        mb.voting_start - INTERVAL '20 minutes' AS registered_at,
        'active'::VARCHAR(20) AS status,
        p.proxy_id
    FROM proxies p
    JOIN meeting_bounds mb ON mb.meeting_no = p.meeting_no
    WHERE p.status = 'confirmed'
      AND p.apartment_no <= mb.max_apt
      AND (p.apartment_no BETWEEN 11 AND 15 OR p.apartment_no BETWEEN 101 AND 120)
),
-- Група C (кв. 16..100 та 121..max_apt): активні власники (для співвласників чергуємо осіб)
picked_owners AS (
    SELECT
        ev.meeting_no,
        ev.apartment_no,
        ev.person_id,
        mb.voting_start,
        mb.status AS meeting_status,
        ROW_NUMBER() OVER (
            PARTITION BY ev.meeting_no, ev.apartment_no
            ORDER BY CASE WHEN ev.meeting_no % 2 = 0 THEN ev.person_id ELSE -ev.person_id END
        ) AS rn
    FROM eligible_voters ev
    JOIN meeting_bounds mb ON mb.meeting_no = ev.meeting_no
    WHERE ev.apartment_no <= mb.max_apt
      AND (ev.apartment_no BETWEEN 16 AND 100 OR ev.apartment_no >= 121)
),
active_owners AS (
    SELECT
        meeting_no,
        apartment_no,
        person_id,
        1 + ((apartment_no + meeting_no) % 3) AS session_id,
        'owner'::VARCHAR(20) AS role,
        CASE
            WHEN apartment_no % 17 = 0 AND meeting_status IN ('finished', 'in_progress')
                THEN voting_start + INTERVAL '12 minutes' -- запізнення після початку голосування
            ELSE voting_start - (((apartment_no % 25) + 1) * INTERVAL '1 minute')
        END AS registered_at,
        'active'::VARCHAR(20) AS status,
        NULL::INT AS proxy_id
    FROM picked_owners
    WHERE rn = 1
)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id)
SELECT * FROM replaced_proxies
UNION ALL
SELECT * FROM replacing_owners
UNION ALL
SELECT * FROM active_proxies
UNION ALL
SELECT * FROM active_owners;

-- 10. Питання порядку денного (600 записів: по 4 на кожні збори)
INSERT INTO agenda_items (meeting_no, item_no, title, status)
SELECT
    m.meeting_no,
    i AS item_no,
    (ARRAY[
        'Затвердження кошторису на ремонт даху',
        'Затвердження тарифу на утримання будинку',
        'Встановлення резервного живлення для ліфтів та насосів',
        'Облаштування укриття та системи відеоспостереження',
        'Ремонт фасадних швів і модернізація освітлення',
        'Обрання членів правління та ревізійної комісії',
        'Затвердження правил паркування та встановлення шлагбаума',
        'Перехід на новий договір з обслуговування теплопункту'
    ])[1 + ((m.meeting_no * 3 + i - 1) % 8)] || ' (збори #' || m.meeting_no || ')' AS title,
    CASE
        WHEN m.status = 'finished' THEN 'closed'
        WHEN m.status = 'in_progress' AND i = 1 THEN 'closed'
        WHEN m.status = 'in_progress' AND i = 2 THEN 'open'
        ELSE 'planned'
    END AS status
FROM meetings m
CROSS JOIN generate_series(1, 4) AS i;

-- 11. Голоси (~81 000 записів: ~73.7 тис. active + ~7.4 тис. annulled виправлень)
WITH base_votes AS (
    SELECT
        a.meeting_no,
        a.item_no,
        r.apartment_no,
        r.person_id,
        r.registered_at,
        m.voting_start,
        ROW_NUMBER() OVER (PARTITION BY a.meeting_no, a.item_no ORDER BY r.apartment_no) AS rn,
        COUNT(*)     OVER (PARTITION BY a.meeting_no, a.item_no) AS cnt
    FROM agenda_items a
    JOIN meetings m
      ON m.meeting_no = a.meeting_no
    JOIN registrations r
      ON r.meeting_no = a.meeting_no
     AND r.status = 'active'
    WHERE a.status IN ('closed', 'open')
      AND (r.apartment_no + a.item_no + a.meeting_no) % 13 <> 0 -- ~8% не голосували (запису немає)
      AND NOT (r.registered_at > m.voting_start AND a.item_no = 1) -- хто запізнився, голосує з питання 2
),
scored_votes AS (
    SELECT
        meeting_no,
        item_no,
        apartment_no,
        person_id,
        registered_at,
        voting_start,
        CASE
            -- Гарантована нічия (postponed) для 4-го питання кожних 15-х зборів
            WHEN item_no = 4 AND meeting_no % 15 = 0 THEN
                CASE
                    WHEN rn <= cnt / 2       THEN 'for'
                    WHEN rn <= (cnt / 2) * 2 THEN 'against'
                    ELSE 'abstain'
                END
            -- Перевага 'against' (rejected) приблизно у третині питань
            WHEN (meeting_no + item_no) % 3 = 0 THEN
                CASE
                    WHEN ((apartment_no * 31 + meeting_no * 17 + item_no * 13) % 100) < 35 THEN 'for'
                    WHEN ((apartment_no * 31 + meeting_no * 17 + item_no * 13) % 100) < 85 THEN 'against'
                    ELSE 'abstain'
                END
            -- Перевага 'for' (accepted) у решті питань
            ELSE
                CASE
                    WHEN ((apartment_no * 31 + meeting_no * 17 + item_no * 13) % 100) < 60 THEN 'for'
                    WHEN ((apartment_no * 31 + meeting_no * 17 + item_no * 13) % 100) < 85 THEN 'against'
                    ELSE 'abstain'
                END
        END AS final_choice
    FROM base_votes
)
INSERT INTO votes (item_no, meeting_no, person_id, apartment_no, choice, created_at, status)
-- Перше анульоване голосування (~10% голосів мали виправлення)
SELECT
    item_no,
    meeting_no,
    person_id,
    apartment_no,
    CASE final_choice
        WHEN 'for'     THEN 'abstain'
        WHEN 'against' THEN 'for'
        ELSE 'against'
    END AS choice,
    GREATEST(
        registered_at + INTERVAL '1 minute',
        voting_start + ((item_no - 1) * INTERVAL '15 minutes') + INTERVAL '2 minutes'
    ) AS created_at,
    'annulled' AS status
FROM scored_votes
WHERE (apartment_no * 7 + item_no * 3 + meeting_no) % 10 = 0

UNION ALL

-- Друге анульоване голосування (~2% голосів виправляли двічі)
SELECT
    item_no,
    meeting_no,
    person_id,
    apartment_no,
    CASE final_choice
        WHEN 'for'     THEN 'against'
        WHEN 'against' THEN 'abstain'
        ELSE 'for'
    END AS choice,
    GREATEST(
        registered_at + INTERVAL '2 minutes',
        voting_start + ((item_no - 1) * INTERVAL '15 minutes') + INTERVAL '4 minutes'
    ) AS created_at,
    'annulled' AS status
FROM scored_votes
WHERE (apartment_no * 7 + item_no * 3 + meeting_no) % 50 = 0

UNION ALL

-- Фінальний активний голос
SELECT
    item_no,
    meeting_no,
    person_id,
    apartment_no,
    final_choice AS choice,
    GREATEST(
        registered_at + INTERVAL '3 minutes',
        voting_start + ((item_no - 1) * INTERVAL '15 minutes') + INTERVAL '7 minutes'
    ) AS created_at,
    'active' AS status
FROM scored_votes;

-- 12. Підрахунок і фіксація результатів для всіх закритих питань
WITH tallied AS (
    SELECT
        a.meeting_no,
        a.item_no,
        COUNT(*) FILTER (WHERE v.choice = 'for')     AS v_for,
        COUNT(*) FILTER (WHERE v.choice = 'against') AS v_against,
        COUNT(*) FILTER (WHERE v.choice = 'abstain') AS v_abstain
    FROM agenda_items a
    LEFT JOIN votes v
      ON v.meeting_no = a.meeting_no
     AND v.item_no = a.item_no
     AND v.status = 'active'
    WHERE a.status = 'closed'
    GROUP BY a.meeting_no, a.item_no
)
UPDATE agenda_items a
SET
    votes_for     = t.v_for,
    votes_against = t.v_against,
    votes_abstain = t.v_abstain,
    decision      = CASE
                        WHEN t.v_for > t.v_against THEN 'accepted'
                        WHEN t.v_against > t.v_for THEN 'rejected'
                        ELSE 'postponed'
                    END,
    closed_by     = 346 + (a.meeting_no % 5),
    closed_at     = m.voting_start + (a.item_no * INTERVAL '15 minutes')
FROM tallied t
JOIN meetings m ON m.meeting_no = t.meeting_no
WHERE a.meeting_no = t.meeting_no
  AND a.item_no = t.item_no;

COMMIT;

-- Оновлюємо статистику для планувальника (важливо перед EXPLAIN ANALYZE)
ANALYZE;