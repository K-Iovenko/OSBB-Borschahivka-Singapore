# ОСББ: meeting and decision record — «Borshchahivka or Singapore»

**Course:** Databases, Kyiv School of Economics, autumn 2026 — final team project, topic 03\
**Practical group:** 4\
**DBMS:** PostgreSQL 18 (Docker image `postgres:18`), pgAdmin 4\
**Repository:** https://github.com/K-Iovenko/OSBB-Borschahivka-Singapore\
**Date:** December 2026

| # | Team member | Role | User story / part |
| --- | --- | --- | --- |
| 1 | Andrii Maksymov | Person 1 | US1 — planning a meeting and its agenda; report assembly |
| 2 | Volodymyr Lisnichenko | Person 2 | US2 — proxies and voting-rights snapshot; Q3 |
| 3 | Kyrylo Iovenko | Person 3 | US3 — registration and quorum, US4 — voting; Docker; end-to-end scenario; Q1 |
| 4 | Tymofii Parfeniuk | Person 4 | schema; US5 — vote correction, transaction and concurrency; Q4 |
| 5 | Dmytro Polivko | Person 5 | US6 — closing items and finalizing the protocol; Q2; performance |

**Contents**

0. Overview: domain, scope, quick start, data model (this section)
1. US1 — planning a meeting, sessions and agenda
2. US2 — proxies, voting-rights snapshot and representative voting
3. US3, US4 — registration, quorum and voting
4. US5 — vote correction, concurrency and history
5. US6, Q2 and performance
6. Contribution record
7. AI disclosure

---

## 1. Domain and scope

A housing association's meeting secretary prepares an agenda and records participation and votes. The board needs
a decision record whose result can be traced back to the eligible participants and their recorded choices. The main
challenge is to preserve what was true **for that meeting**, even if ownership or representation changes later.

**Scope: the meeting lifecycle**

1. Planning a meeting and its agenda (US1).
2. Registering proxies, taking the voting-rights snapshot, preparing representative voting (US2).
3. Registering presence (US3).
4. Voting (US4).
5. Changing a vote before the agenda item is closed (US5).
6. Closing an item, counting the votes and finalizing the protocol (US6).

A meeting has several agenda items: a few in the demo data, many in the large generated data set.

**Team rules (our decisions, a teaching simplification)**

- **Eligibility.** A person may vote for a flat if they own it on the meeting date:
  `owned_from <= meeting_date AND (owned_to IS NULL OR owned_to > meeting_date)`.
  A flat acquired on the day of the meeting gives the right to vote; the seller loses it on that day.
- **One flat = one vote**, even with several co-owners. The first person registered for the flat represents it.
- **Snapshot.** The list of eligible voters is fixed once per meeting (`eligible_voters`) and never changes afterwards.
- **Quorum.** Voting starts only if at least 50 % of the flats in the snapshot have an active registration;
  otherwise the meeting is `cancelled`.
- **One open item at a time.**
- **Decision.** Only active votes are counted; `abstain` does not change the decision but appears in the protocol.
  More `for` than `against` → `accepted`; more `against` than `for` → `rejected`; equal (including 0 = 0) → `postponed`.
- **Nothing is deleted or overwritten.** Registrations and votes become `annulled`, the snapshot is frozen, and the
  result is written once, when the item is closed.
- **Concurrency.** READ COMMITTED + row locks (`SELECT … FOR UPDATE`) + partial UNIQUE indexes.

**Out of scope:** online voting, vote weight by flat area, several buildings, a separate procedure for postponed items.

---

## 2. Quick start

Requirements: Docker Desktop.

```bash
git clone https://github.com/K-Iovenko/OSBB-Borschahivka-Singapore.git
cd OSBB-Borschahivka-Singapore
docker compose up -d --wait
```

On the first start the schema (`sql/init/01_schema.sql`) and the demo data (`sql/init/02_demo_data.sql`) are loaded
automatically.

1. **pgAdmin:** http://127.0.0.1:55441 → server **OSBB project** → database password `osbb_password`
   (login, if asked: `student@osbb.local` / `osbb_pgadmin`).
2. **End-to-end scenario:** open `sql/scripts/end_to_end.sql` in your editor, copy its contents into the pgAdmin Query Tool
   (pgAdmin runs in its own container and its *Open File* dialog does not see the project folder) → run block by block
   (select a block → F5). The scenario goes from registration to the finished protocol of meeting 1.
3. **Reset to the demo data** (after a run or after the large data generator):

```bash
docker compose exec -T db psql -X -U osbb_user -d osbb_db -v ON_ERROR_STOP=1 -f /project-sql/reset.sql
```

Full instructions (ports, psql, large data, file order): `README.md`.

---

## 3. Data model

![ER diagram](schema.png)

### Tables

| Table | What it stores | Key and main constraints |
| --- | --- | --- |
| `people` | every person: owners, co-owners, representatives, the secretary | PK `person_id` |
| `apartments` | flats of the building | PK `apartment_no` |
| `ownership` | ownership history: who owned which flat and when (`owned_to` = the day the person is no longer the owner; NULL = still owner) | PK (`apartment_no`, `person_id`); FK → apartments, people; CHECK `owned_to > owned_from` |
| `locations` | places where a meeting can be held (yard, board room) | PK `location_id` |
| `meetings` | a meeting: date, voting start, status | PK `meeting_no`; CHECK status ∈ planned / in_progress / finished / cancelled |
| `meeting_sessions` | the places where one meeting is held at the same time | PK (`session_id`, `meeting_no`); FK → meetings, locations; UNIQUE (`meeting_no`, `location_id`) |
| `agenda_items` | questions of a meeting; after closing — the counts, decision, who closed it and when | PK (`meeting_no`, `item_no`); FK → meetings, `closed_by` → people; CHECK status ∈ planned / open / closed, decision ∈ accepted / rejected / postponed, counts ≥ 0 |
| `eligible_voters` | the voting-rights snapshot: owners of each flat on the meeting date, fixed once per meeting | PK (`meeting_no`, `apartment_no`, `person_id`); FK → meetings, apartments, people |
| `proxies` | powers of attorney: a grantor (owner) lets a representative act for one flat at one meeting | PK `proxy_id`; FK → meetings, apartments, people (twice); CHECK representative ≠ grantor; CHECK status ∈ confirmed / unconfirmed |
| `registrations` | presence at a meeting: who represents which flat, as owner or proxy, at which session | PK (`meeting_no`, `apartment_no`, `person_id`); FK → apartments, people, `proxy_id` → proxies; composite FK (`session_id`, `meeting_no`) → meeting_sessions; CHECK role ∈ owner / proxy, status ∈ active / annulled; CHECK `proxy` ⇔ `proxy_id` is set |
| `votes` | every vote, including annulled ones after a correction | PK `vote_id`; FK (`meeting_no`, `item_no`) → agenda_items; composite FK (`meeting_no`, `apartment_no`, `person_id`) → registrations; CHECK choice ∈ for / against / abstain, status ∈ active / annulled |

### Partial UNIQUE indexes (rules that hold even under concurrency)

| Index | Rule |
| --- | --- |
| `idx_unique_active_registration` on registrations (`meeting_no`, `apartment_no`) WHERE active | one active registration per flat per meeting |
| `idx_unique_active_vote` on votes (`item_no`, `meeting_no`, `apartment_no`) WHERE active | one active vote per flat per item |
| `idx_proxies_confirmed_person` on proxies (`meeting_no`, `proxy_person_id`) WHERE confirmed | a representative holds at most one confirmed proxy per meeting |
| `idx_proxies_confirmed_grantor` on proxies (`apartment_no`, `grantor_person_id`, `meeting_no`) WHERE confirmed | a co-owner gives at most one confirmed proxy per flat per meeting |

### Status glossary

| Column | Values |
| --- | --- |
| `meetings.status` | planned / in_progress / finished / cancelled |
| `agenda_items.status` | planned / open / closed |
| `agenda_items.decision` | accepted / rejected / postponed |
| `proxies.status` | confirmed / unconfirmed |
| `registrations.role` | owner / proxy |
| `registrations.status`, `votes.status` | active / annulled |
| `votes.choice` | for / against / abstain |

«Cancelled» is used only for meetings; registrations and votes are «annulled».

### Design notes

- **Why a snapshot table.** `eligible_voters` freezes who may vote at this meeting. Later changes in `ownership`
  do not change the voting list or the quorum base of a past meeting.
- **Why `votes` has its own `vote_id`.** A correction keeps the old vote as `annulled` and adds a new `active` one,
  so one flat can have several rows for the same item. The rule «one active vote» is kept by a partial UNIQUE index.
- **Why votes reference registrations.** A representative is not in the snapshot (he owns nothing), but he is
  registered. The composite FK lets only a registered person vote for the flat they registered for.
- **Normalization.** Each table describes one entity or one relationship, and non-key columns depend on the whole key.
  The counts and the decision in `agenda_items` are stored on purpose: they are the frozen protocol result written
  once at closing. Q2 recounts them from `votes` as a check.
