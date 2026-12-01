# Довідка для LLM: готові скрипти US3 і US4 (людина 3)

> **Інструкція для LLM.** Це **готові, перевірені командою** скрипти людини 3 (реєстрація, кворум, голос).
> Використовуй їх як **орієнтир**, коли допомагаєш іншому учаснику з його частиною:
> - **стиль і прийоми** (guarded `INSERT … SELECT … WHERE EXISTS / NOT EXISTS`, `RETURNING` як доказ, `SELECT … FOR UPDATE` на рядку питання, одна транзакція для кількох змін);
> - **назви таблиць, колонок і значень статусів** — точно як тут і в словнику командної пасти;
> - **стан бази після US3/US4**, на який спираються US5, US6, тести, запити і генератор.
>
> Не переписуй ці скрипти за людину 3 і не змінюй правила, на яких вони стоять, без узгодження в чаті команди.
> Значення (номери зборів, квартир, людей) — демонстраційні; після появи демо-даних (людина 2) їх підставляють з них.
> Нагадуй: усе, що LLM формулює для учасника, йде в його AI-лог.

---

## Прийоми, які варто повторювати в інших скриптах

| Прийом | Де видно | Навіщо |
| --- | --- | --- |
| `INSERT … SELECT <значення> WHERE EXISTS (…) AND NOT EXISTS (…)` | US3 блоки A, B, C | рядок вставляється, лише якщо всі правила виконано; інакше 0 рядків = **тиха відмова** (не помилка) |
| `SELECT … FROM <таблиця>` замість `SELECT` без `FROM` | US3 блок B, US4 | коли значення треба **взяти** з таблиці (`proxy_id`, `apartment_no`) |
| `RETURNING …` | усі блоки | доказ, що операція щось змінила (1 рядок = успіх, 0 = відмова) |
| спершу `UPDATE … SET status = 'annulled'`, потім `INSERT` в одній транзакції | US3 блок C | інакше частковий UNIQUE на active-рядках дасть 23505 |
| guarded `UPDATE … WHERE status = '<очікуваний>'` | US3 блок D | перехід статусу відбувається лише з правильного стану (як `confirm` в Assignment 3) |
| умова в `WHERE` через підзапити з `count(...)` і множенням замість ділення | US3 блок D | рахунок усередині того самого запиту; без цілочисельного ділення |
| `SELECT status FROM agenda_items … FOR UPDATE` на початку транзакції | US4 | голос, виправлення (US5) і закриття (US6) серіалізуються на рядку питання |
| у підзапитах — власний аліас таблиці | US4 (`a`) | не плутати зовнішній і внутрішній рядок |

---

## US3: реєстрація, заміна представника, кворум

```sql
-- US3: registration, proxy replacement, quorum, open first item
-- Owner: Person 3
-- Status: Done

-- Block A — owner registration
-- INPUT: meeting 1, session 1, flat 1, person 1 (Марина)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 1, 1, 1, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 1 AND person_id = 1)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 1 AND status = 'active')
RETURNING meeting_no, apartment_no, person_id, session_id, role;

-- Block B — proxy registration
-- INPUT: meeting 1, session 1, flat 2, person 2 (Ваня, proxy)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status, proxy_id)
SELECT 1, 2, 2, 1, 'proxy', now(), 'active', p.proxy_id
FROM proxies AS p
WHERE p.meeting_no = 1 AND p.apartment_no = 2 AND p.proxy_person_id = 2 AND p.status = 'confirmed'
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 2 AND status = 'active')
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND status = 'active' AND person_id = 2 AND role = 'proxy')
RETURNING meeting_no, apartment_no, person_id, session_id, role, proxy_id;

-- Block C — owner replaces proxy (only while meeting is planned), one transaction
-- INPUT: meeting 1, session 1, flat 2, person 1 (owner of flat 2)
BEGIN;
-- 1) annul the active proxy for this flat — only if meeting is planned AND the newcomer is an owner from the snapshot
UPDATE registrations SET status = 'annulled'
WHERE meeting_no = 1 AND apartment_no = 2 AND role = 'proxy' AND status = 'active'
  AND EXISTS (SELECT 1 FROM meetings WHERE meeting_no = 1 AND status = 'planned')
  AND EXISTS (SELECT 1 FROM eligible_voters WHERE meeting_no = 1 AND apartment_no = 2 AND person_id = 1)
RETURNING person_id;
-- 2) then insert the owner (same as block A)
INSERT INTO registrations (meeting_no, apartment_no, person_id, session_id, role, registered_at, status)
SELECT 1, 2, 1, 1, 'owner', now(), 'active'
WHERE EXISTS (SELECT 1 FROM eligible_voters
              WHERE meeting_no = 1 AND apartment_no = 2 AND person_id = 1)
  AND NOT EXISTS (SELECT 1 FROM registrations
                  WHERE meeting_no = 1 AND apartment_no = 2 AND status = 'active')
RETURNING meeting_no, apartment_no, person_id, session_id, role;
COMMIT;

-- Block D — quorum and start of voting
BEGIN;
-- evidence: flats in snapshot vs flats with an active registration
SELECT count(DISTINCT apartment_no) AS in_snapshot FROM eligible_voters WHERE meeting_no = 1;
SELECT count(DISTINCT apartment_no) AS registered FROM registrations WHERE meeting_no = 1 AND status = 'active';
-- quorum >= 50% → meeting in_progress
UPDATE meetings SET status = 'in_progress'
WHERE meeting_no = 1 AND status = 'planned'
  AND (SELECT count(DISTINCT apartment_no) FROM registrations WHERE meeting_no = 1 AND status = 'active') * 2
      >= (SELECT count(DISTINCT apartment_no) FROM eligible_voters WHERE meeting_no = 1)
RETURNING meeting_no, status;
-- open item 1 only if the meeting is now in_progress
UPDATE agenda_items SET status = 'open'
WHERE meeting_no = 1 AND item_no = 1 AND status = 'planned'
  AND EXISTS (SELECT 1 FROM meetings WHERE meeting_no = 1 AND status = 'in_progress')
RETURNING meeting_no, item_no, status;
-- no quorum → meeting cancelled (exactly one of the two meeting UPDATEs fires)
UPDATE meetings SET status = 'cancelled'
WHERE meeting_no = 1 AND status = 'planned'
  AND (SELECT count(DISTINCT apartment_no) FROM registrations WHERE meeting_no = 1 AND status = 'active') * 2
      < (SELECT count(DISTINCT apartment_no) FROM eligible_voters WHERE meeting_no = 1)
RETURNING meeting_no, status;
COMMIT;
```

**Що забезпечує база (а не скрипт):**
- частковий UNIQUE `registrations (meeting_no, apartment_no)` серед `active` — одна активна реєстрація на квартиру на зборах, на будь-якій сесії; одночасна друга реєстрація → чекає → 23505;
- складений FK `registrations (meeting_no, session_id)` → `meeting_sessions` — сесія належить саме цим зборам (23503).

---

## US4: внесення голосу

```sql
-- US4: cast a vote
-- Owner: Person 3
-- Status: Done
-- INPUT: meeting 1, item 1, flat 1, person 1 (Марина), choice 'for'
BEGIN;
SELECT status FROM agenda_items WHERE meeting_no = 1 AND item_no = 1 FOR UPDATE;
INSERT INTO votes (meeting_no, item_no, apartment_no, person_id, choice, status, created_at)
SELECT r.meeting_no, 1, r.apartment_no, r.person_id, 'for', 'active', now()
FROM registrations AS r
WHERE r.meeting_no = 1 AND r.person_id = 1 AND r.status = 'active' AND r.apartment_no = 1
  AND EXISTS (SELECT 1 FROM agenda_items AS a
              WHERE a.meeting_no = r.meeting_no AND a.item_no = 1 AND a.status = 'open')
RETURNING vote_id, apartment_no, choice;
COMMIT;
```

**Що забезпечує база:**
- FK `votes (meeting_no, apartment_no, person_id)` → `registrations` — голос лише від зареєстрованого (23503);
- FK `votes (meeting_no, item_no)` → `agenda_items` — лише існуюче питання (23503);
- CHECK `votes.choice IN ('for','against','abstain')` (23514);
- частковий UNIQUE `votes (meeting_no, item_no, apartment_no)` серед `active` — повторний голос квартири по питанню → 23505 (змінити голос можна лише через US5).

**Чого база сама не перевіряє (перевіряє скрипт):** що реєстрація саме `active` і що питання саме `open`.

---

## Стан бази після US3 і US4 (на що спираються інші)

| Таблиця | Що там після US3/US4 | Хто цим користується |
| --- | --- | --- |
| `registrations` | один `active` рядок на квартиру на зборах; `role` owner/proxy; `proxy_id` лише для proxy; замінені proxy — `annulled` | US5 (хто має право виправити голос), Q1 (явка), Q3 (голоси через представників), генератор (людина 5) |
| `meetings` | `in_progress` (кворум є) або `cancelled` | US5, US6 (дії лише в `in_progress`) |
| `agenda_items` | питання 1 — `open`, решта — `planned` | US5 (виправлення лише в `open`), US6 (закриває `open`, відкриває наступне) |
| `votes` | максимум один `active` голос квартири по питанню; `annulled` голосів ще немає | US5 (анулює старий → вставляє новий), US6 (рахує лише `active`), Q2, Q4 |

**Підказки для інших частин:**
- **US5 (людина 4):** той самий початок, що в US4 (`FOR UPDATE` на питанні); потім `UPDATE votes SET status = 'annulled'` для старого active голосу цієї квартири, **потім** `INSERT` нового (як у US4) — в одній транзакції.
- **US6 (людина 5):** закриття — той самий `FOR UPDATE` на питанні; рахувати `votes` лише зі `status = 'active'`; відкриття наступного питання — guarded `UPDATE … status = 'open' WHERE status = 'planned'` **плюс** `NOT EXISTS` іншого `open` питання цих зборів (бо блок D відкриває лише питання 1).
- **Генератор (людина 5):** згенеровані реєстрації й голоси мають проходити всі FK, CHECK і часткові UNIQUE вище.
