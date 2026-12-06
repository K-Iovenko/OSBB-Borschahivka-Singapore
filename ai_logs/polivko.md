# AI log - Dmytro Polivko (Person 5, US6, Q2, performance)

**Tool:** Claude (claude.ai, model Claude Opus), one long chat in Ukrainian.

**Period:** 2026-11-17 - 2026-12-06.

**Rule I followed:** I wrote and ran my own SQL. Claude explained the concepts, gave skeletons with blanks (`___`), checked my answers and ran my files on its own test PostgreSQL copy of our repository to find errors. I filled the blanks, ran every block myself in pgAdmin and wrote down my own results. When Claude wrote a file or a text itself, it is listed below as AI-written.

## 1. My scripts - written by me, reviewed by Claude

|Date|What I asked (original prompt, shortened)|Affected files|What Claude did|How I checked|
|-|-|-|-|-|
|12-03|«давай починати», «поясни що означає кожен елемент», «перевір чи нормальна моя частина»|sql/scripts/us6_close_finalize.sql|gave a skeleton with blanks (A1-A11, B1-B2, C1-C2) and explained every line; reviewed my answers: `FOR UPDATE` instead of `BEGIN`, missing quotes around `'active'`, `CASE` must compare vote counts (`c.f`, `c.ag`), not the status, `anulate` is not in our dictionary (`postponed`), `closed_by` needs a person_id (11), missing commas in `SET`, `'open'` (not `'closed'`) in B2, `'finished'` (not `'in_progress'`) in C1; ran my whole file on a clean test DB and found a missing `;` after `COMMIT`, a missing `BEGIN;` before closing 1.2 and that Block C could not work before 1.2 was voted and closed|ran each block in pgAdmin after end_to_end.sql STEP 0-3: 1.1 -> rejected 1/2/0, 1.2 -> postponed 1/1/1, meeting -> finished; ran the file a second time -> every `UPDATE` returned 0 rows (N1-N3)|
|12-04|«що я маю зробити у Q2?»|sql/queries/queries.sql (Q2)|explained what a business query needs (JOIN, aggregation, meaning of one row); gave a skeleton; explained `LEFT JOIN` vs `JOIN`, `count(v.vote_id)` vs `count(*)`, and why `v.status = 'active'` stays in `ON`|ran on demo data: 3 rows (3.1 3/1/0 accepted, 3.2 1/2/1 rejected, 4.1 2/1/1 accepted); the annulled vote of Олег in 3.1 is not counted|
|12-05|«давай ми будемо разом робити у чаті по-кроково»|sql/perf/04_index_experiment.sql|explained what an index is, `EXPLAIN (ANALYZE, BUFFERS)`, Seq Scan vs Bitmap Index Scan, buffers and the cost of an index; suggested two queries after testing them on its copy of the generator data (warned that votes (meeting_no, item_no) duplicates `idx_unique_active_vote`); explained my plans line by line; reviewed my file: duplicated Query 1 block and a missing `EXPLAIN` after the index|I ran every step myself on the generator data and wrote my own numbers into the file: flat 37 ~19-23 ms -> ~1 ms, buffers 734 -> 563, 567 rows before and after, index 600 kB, insert of 10 000 votes ~352 ms -> ~358 ms; meeting 77 ~1.9 ms before and after, buffers 27 -> 15|

## 2. Files and texts written by Claude at my request

|Date|Prompt (shortened)|File / text|How I checked / changed|
|-|-|-|-|
|11-17|«напиши як може виглядати повний user story», «напиши що мені треба написати»|user story 6 (team doc): example draft for open decisions, marked-up edits of my draft|I rewrote it myself; the team decided the open rules (threshold, tie -> postponed, all items must be discussed)|
|11-19|«перекласти мій текст на англійську, максимально проста мова»|English version of user story 6|read it, shortened the concurrency part, fixed typos it pointed out|
|12-03|«перевір чи нормальна моя частина»|corrected full version of us6_close_finalize.sql (added `;`, votes on 1.2 copied from the US4 block, closing 1.2, comments N1–N3)|compared it with my file, fixed the remaining `BEGIN;` myself, ran it on a clean DB, merged as PR #4|

**Other help:** git basics (clone instead of ZIP, own branch, commit, push, pull request, squash and merge), Docker reset (`docker compose down -v`), pgAdmin password.

## 3. Report section

**File:** report/05_performance.md (12-05).

**My part:** I explained in Ukrainian, in my own words, what US6 does, the decision rule, the error cases, Q2 and the index results; ran every query and measured all numbers myself.

**Claude's part:** gave the section skeleton with my numbers in the tables, translated and shortened my explanations into English, and checked the final file.

**My check:** I compared every number in the section with my own pgAdmin runs.