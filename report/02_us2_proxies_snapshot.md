# Process: proxies, voting rights snapshot and representative voting (US2, Q3)

Author: Volodymyr Lisnichenko (Person 2)
Scripts: sql/scripts/us2\_proxies\_snapshot.sql, sql/queries/queries.sql, sql/queries/rules\_tests.sql.
All results below are from the universal demo data (meeting 1 planned with snapshot ready, meeting 2 planned without snapshot, meeting 3 finished, meeting 4 in\_progress).

## 1\. What the scripts do

**US2 — proxies and the voting-rights snapshot**

|Step|Action|Result on demo data (meeting 2, flat 3 and flat 12)|
|-|-|-|
|1|Co-owners submit proxies prior to the meeting (Андрій, flat 3 to Іван; Петро, flat 12 to Степан)|INSERT 2 rows (status = 'unconfirmed')|
|2|Secretary verifies meeting status(planned),active ownership on check date, single proxy per co-owner, single foreign flat limit per representative, and grantor <> proxy|UPDATE 2 rows (status = 'confirmed')|
|3|Generate immutable voting rights snapshot (eligible\_voters) on the day of meeting 2 prior to registration|INSERT 7 rows (5 flats: flats 1, 3, 5, 7, 12)|
|4|Downgrade confirmed proxies whose grantors are absent from the snapshot (Петро sold flat 12 before meeting 2)|UPDATE 1 row (proxy #13 status = 'unconfirmed')|

**Snapshot atomicity proof:** Steps 3 and 4 execute inside a single atomic transaction (BEGIN ... COMMIT). If an error occurs during snapshot generation or proxy synchronization, ROLLBACK aborts the entire operation, preventing partial states where a new owner is listed in eligible\_voters while an obsolete proxy remains confirmed.

## 2\. Which rule is protected by whom

|Rule|Database|Script|Evidence|
|-|-|-|-|
|Meeting must be planned when issuing/confirming proxies|—|WHERE m.status = 'planned' in INSERT and UPDATE|Late submission on meeting 4 (in\_progress) — 0 rows affected|
|Grantor must be an owner or co-owner on verification date|— (FKs only check that the flat and the person exist)|EXISTS on ownership with half-open interval owned\_from <= date AND (owned\_to IS NULL OR owned\_to > date)|Non-owner (Іван for flat 12) — 0 rows updated|
|Representative represents at most one foreign flat per meeting|Partial UNIQUE (meeting\_no, proxy\_person\_id) WHERE status = 'confirmed' on proxies|NOT EXISTS in UPDATE proxies checking existing confirmed proxy|Direct UPDATE of proxy 8 (Іван already confirmed for flat 12 on meeting 1) — 23505|
|Co-owner has at most one confirmed proxy per flat per meeting|Partial UNIQUE (apartment\_no, grantor\_person\_id, meeting\_no) WHERE status = 'confirmed' on proxies|NOT EXISTS filtering grantor\_person\_id with status = 'confirmed'|Second proxy from Андрій for flat 3 — 0 rows updated|
|Principal cannot be their own representative (grantor <> proxy)|CHECK (proxy\_person\_id <> grantor\_person\_id)|Filter p.grantor\_person\_id <> p.proxy\_person\_id in INSERT and UPDATE|Self-proxy (Ніна to Ніна) — 0 rows inserted|
|Voting rights snapshot is generated once and immutable|Composite PK (meeting\_no, apartment\_no, person\_id) on eligible\_voters|NOT EXISTS in INSERT INTO eligible\_voters checking if meeting snapshot already exists|Re-running snapshot script — 0 rows inserted; direct duplicate insert — 23505|
|Proxy status values restricted to domain dictionary|CHECK (status IN ('confirmed', 'unconfirmed'))|—|Inserting proxy with status 'cancelled' — 23514|
|Apartment must exist in building registry|FK proxies.apartment\_no -> apartments.apartment\_no|—|Inserting proxy for flat 999 — 23503|

**Why UPDATE status must follow snapshot generation:** When ownership changes prior to the meeting (e.g., flat 12 transferred from Петро to Ніна on 2026-03-20), the snapshot on 2026-04-15 captures Ніна. The subsequent UPDATE proxies SET status = 'unconfirmed' references the newly populated eligible\_voters to invalidate proxies granted by former owners.

**Why half-open interval owned\_to > meeting\_date matters:** owned\_to records the exact date ownership terminates. If an apartment is sold on the day of the meeting (owned\_to = meeting\_date), the seller is excluded from the snapshot and the buyer (owned\_from = meeting\_date) holds the voting right.

## 3\. Transactions, rollback and concurrency

* **Snapshot atomicity (COMMIT vs ROLLBACK):**



* **Normal path (COMMIT):** On meeting 2 (2026-04-15), the transaction inserts 7 eligible voter records into eligible\_voters and updates proxy #13 (Петро to Степан) to unconfirmed. After COMMIT, participants can register.



**Failure path (ROLLBACK):** If the snapshot query fails or encounters a constraint violation, ROLLBACK restores the previous state: eligible\_voters remains empty for meeting 2, and existing proxy records retain their pre-transaction statuses.

**Concurrent proxy confirmations:** If two co-owners of different apartments simultaneously confirm proxies assigning the same representative (e.g., Іван) for the same meeting, the partial unique index idx\_proxies\_confirmed\_person forces serial execution. Transaction 1 succeeds; Transaction 2 blocks and fails with ERROR 23505 (unique\_violation).



**Concurrent snapshot generation:** If two secretaries trigger snapshot generation for the same meeting concurrently, composite PK (meeting\_no, apartment\_no, person\_id) on eligible\_voters prevents duplicate records; the second transaction aborts on duplicate key violation (23505).



4\. Business query Q3 — representative voting share

**Row grain:** 1 row = summary statistics for one meeting (meeting\_no), showing total active votes, proxy votes, owner votes, and percentage share.

**Sample output on demo data (after US5 `COMMIT`):**

|meeting\_no|meeting\_date|meeting\_status|total\_active\_votes|proxy\_votes|owner\_votes|proxy\_share\_pct|
|-|-|-|-|-|-|-|
|1|2026-03-15|planned|0|0|0|0.0|
|2|2026-04-15|planned|0|0|0|0.0|
|3|2026-02-15|finished|8|2|6|25.0|
|4|2026-03-18|in\_progress|7|0|7|0.0|

## 4\. Negative and alternative cases

|Scenario|Input / Action|Expected Result|Actual Result on Demo Data|
|-|-|-|-|
|Non-owner issues proxy|Іван (flat 12, non-owner) issues proxy #14 to Оля|Proxy remains unconfirmed|UPDATE 0, status remains unconfirmed|
|Exceeding foreign flat limit|Оля (flat 5) nominates Іван (already holds proxy #11 for flat 3)|Proxy remains unconfirmed|UPDATE 0; direct force UPDATE raises 23505|
|Duplicate proxy by same co-owner|Андрій (flat 3) issues second proxy #16 to Марина|Proxy remains unconfirmed|UPDATE 0, status remains unconfirmed|
|Principal equals representative|Ніна nominates Ніна for flat 12|Script rejects submission|INSERT 0 0 (0 rows inserted)|
|Submission after meeting starts|Ніна issues proxy #18 on meeting 4 (in\_progress)|Script rejects submission|INSERT 0 0 (0 rows inserted)|
|Multiple co-owners issue proxies|Flat 3: Андрій issues #11 (Іван), Олена issues #12 (Оксана)|Both proxies confirmed|Both updated to confirmed; US3 registration handles priority|
|Owner sells flat prior to meeting|Петро issues proxy #13 on 2026-03-15, sells flat on 2026-03-20|Proxy revoked upon snapshot|Proxy #13 updated from confirmed to unconfirmed|

## 5\. Limitations

In plain SQL scripts (without a `DO $$ ... $$` block or stored procedures), conditional business rules (such as grantor <> proxy or maximum one confirmed proxy per co-owner) rely on guarded WHERE clauses returning 0 affected rows rather than raising explicit custom exception messages.



Verification dates (2026-04-10 and 2026-03-15) and meeting identifiers are hardcoded parameters in the demonstration scripts; in production, these would be supplied dynamically via application query parameters.



The system does not maintain a separate audit history table for proxy status transitions (e.g., logging exact timestamps and secretary IDs when a proxy moves from unconfirmed to confirmed and back to unconfirmed).

