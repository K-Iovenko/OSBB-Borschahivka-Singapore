1.  Iovenko Kyrylo - @Kyrylo Iovenko

2.  Dmytro Polivko - @Dmytro Polivko

3.  Tymofii Parfeniuk - @Tymofii Parfeniuk

4.  Andrii Maksymov - @Maksymov Andrii

5.  Volodymyr Lisnichenko - @Lisnichenko Volodymyr

*Team name is a play of words - we are either as humbly good (goated) as Borschagivka (Sofiivska) or as perspective as S1ngapoore*<img src="media/image1.png" style="width:6.26772in;height:8.90278in" />

**The start of voting and question order**

\- When the voting starts the secretart checks quorum: there must be at least of 50% of flats present at the snapshot that are eligible (have an acting registration).

\- Quorum is achieved -\> voting transfers to “active”, if Quorum is not achieved -\> “cancelled”

\- Only one question at a time

**Decision threshold (Our decision)**

\- Only active votes are counted

\- “For” \> “Against” = Successful vote, “For” \< “Against” = Failed vote, “For” = “Against” = Postponed vote (no mechanism for postponed vote)

\- «Abstained” does not influence decisions, but is present in protocol

\- If either all abstained or nobody voted (0 = 0) -\> postponed

**General rules**

\- Nothing is deleted nor overwritten: Registrations and votes are nullified, snapshot is frozen

\- Cancelled vote is “annulled”

\- All simultaneous actions are locked in this way: READ COMMITTED + locks (SELECT … FOR UPDATE).

### **User Story 1. Planning a meeting and its agenda**

**As a** secretary or head of the board,

**I want** to create a meeting record and add agenda items to it,

**so that** we can set the date, time, and list of topics for the upcoming vote.

**Preconditions:**

- The initiative group or the board has decided to hold a meeting.

**Steps:**

1.  The secretary enters the details for the new meeting: the date (meeting_date) and the voting start time (voting_start).

2.  We check that the chosen date and start time are not in the past.

3.  We save the new meeting to the database with the status "planned".

4.  The secretary adds agenda items to this meeting one by one.

5.  We check that an item with the same number or wording hasn't already been added to this meeting.

6.  We save each agenda item with the status "planned".

**Result:**

- A new meeting record with the status "planned" is created in the database.

- Linked agenda item records with the status "planned" are added.

**What can go wrong:**

1.  Trying to create a meeting with a date in the past → rejected.

2.  Trying to add two identical items (or items with the same number) to the same meeting → rejected.

3.  Trying to change an item's status to "open" if the meeting hasn't started yet (the meeting status is still "planned") → rejected.

**Rules this story relies on:**

- Meetings and agenda items have statuses and transitions (meetings: planned / in progress / finished / cancelled; items: planned / open / closed).

- An action is only allowed in the right status.

**Concurrent actions:**

- T1/T2 conflict: Two admins try to create the same meeting or add the same item at the same time — the database should block duplicates (for example, using a unique constraint on the item number within the same meeting).

**Entities:**

- meetings (meetings)

- agenda items (agenda_items)

**User Story 2. Proxies and the Record Date for Voting Rights**

As the secretary of the meeting,

I wish to register and verify proxies from owners (co-owners) prior to the meeting,

and, on the day of the meeting, generate a fixed list of voting rights, so that during participant registration, it is clear exactly who is entitled to vote for each apartment,

and so that the final minutes are based on this immutable snapshot, even if ownership changes subsequently.

**Precondition:**

\- The meeting has been created and has a status of "scheduled."

\- The database contains information about apartments, individuals, and the history of apartment ownership

(an apartment may have a single owner or multiple co-owners simultaneously).

**Steps:**

Part 1. Proxies (prior to the meeting date):

1\. An apartment owner or co-owner issues a proxy to a representative for a specific meeting.

The proxy is recorded with the status "unconfirmed."

2\. The secretary verifies that:

\- the meeting has the status "scheduled" (has not yet begun);

\- the principal is currently an owner or co-owner of the apartment in question;

\- the co-owner does not already have another confirmed proxy for this apartment for the same meeting;

\- the representative does not already hold a confirmed proxy for a different apartment for the same meeting

(a maximum of one "other" apartment is permitted).

-the principal is not the same person as the representative.

3\. If all checks are passed \> the proxy status is updated to "confirmed."

If not \> it remains "unconfirmed."

Part 2. Snapshot of Voting Rights (on the day of the meeting, prior to the start of registration):

4\. The Secretary initiates the generation of the voting rights list.

5\. Verifies that a list for this specific meeting has not yet been generated.

6\. Records all owners and co-owners of each apartment as of the date of the meeting

in the voting rights list for this meeting. This list remains unchanged thereafter.

7\. For proxies from individuals not included in the snapshot (e.g., those who sold their apartment before the day of the meeting),

the status is set to "unconfirmed."

**Result:**

\- A fixed list of voting rights for this meeting has been established.

\- Valid proxies have the status "confirmed" and are ready for verification during registration .

**What could go wrong:**

1\. A proxy is submitted by someone who is neither the owner nor a co-owner – rejection.

2\. The representative already holds a confirmed proxy for a different apartment for this meeting – rejection.

3\. The same co-owner submits a second proxy for the same apartment for the same meeting– rejection.

4\. Two different co-owners of the same apartment issue proxies to different representatives–

both may be confirmed ; however, during registration , the representative who registers first will be the one accepted, provided that none of the co-owners are present in person.

5\. If an owner issued a proxy but sold the apartment before the date of the meeting (or revoked proxy ), the new owner is included in the snapshot, and the proxy is marked as "unconfirmed."

6\. Any attempt to modify the list of voting rights after it has been generated, or to submit a proxy after the meeting has commenced, will be rejected.

**Rules governing the process:**

\- The owner (or co-owners) of an apartment as of the date of the meeting holds the voting right; the record is fixed for a specific meeting and remains unchanged.

\- One apartment = one vote (even if multiple co-owners are listed for it in the record).

\- A co-owner may grant a proxy to anyone; a tenant does not have an independent right to vote but may act as a representative via a proxy .

-A proxy is valid for a single meeting and must be confirmed prior to that meeting.

\- Proxy statuses: "confirmed" / "unconfirmed."

\- An individual may represent a maximum of one apartment belonging to another party (in addition to their own, if they are an owner).

**Concurrent actions:**

\- Two owners of different apartments simultaneously confirm proxies for the same individual –\>

only one should be processed; the other will be rejected.

\- Two secretaries simultaneously generate a snapshot for the same meeting –\> the snapshot is generated only once

(the key "meeting + apartment + person" prevents the creation of duplicates).

Tables: people, apartments, ownership, meetings, proxies (status: confirmed / unconfirmed),

eligible_voters (snapshot).

### **User Story 3. Registration of presence**

As a member of meeting (voting) (owner, coowner, or proxy), I want to register my presence at the meeting, to have a right to vote for my flat and be accounted at the quorum

**Prerequisites:**

- meetings are planned and organised; the snapshot is formed (eligible voters)

- Proxies are announced and confirmed

**Steps:**

1.  A person arrives at the meeting (even after the start).

2.  Secretary checks that a person is in the snapshot and represents the exact flat, or is a proxy representing this flat

3.  If you are a proxy - secretary checks, if the power of attorney is granted by the owner. It is active for this meetings and is confirmed; proxy can represent only one flat (other than his)

4.  Secretary checks if the registration for the flat is active:

    - If not -\> add the registration

    - Proxy is registrated, but the owner comes before the meeting starts -\> proxy registration is annulled (not deleted), owner or coowner is registered in turn

    - Owner is registered -\> highest priority, refusal to everybody else

    - Owner is registered, coowner comes -\> refusal (those who is registerd first is in charge and has a higher priority)

5.  Write details: meetings, flat, who came, role(owner/proxy), time, status, power of attorney confirmation

**Result:**

- Active registration record appeared for a flat at a meeting

- If there was a swap - old registrations of proxies have the "annulled" status

**What can go wrong:**

1.  A person is absent from the snapshot, and no power of attorney -\> refusal

2.  Renter comes with no attorney agreement -\> refusal (not in the snapshot)

3.  One person is registered twice for the same flat - refusal

4.  Another coowner was registered before -\> refusal (right of priority)

5.  Attorney agreement is not confirmed or is confirmed for other meetings -\> refusals

6.  Proxy represents several flats -\> refusal (at most one flat)

7.  Proxy has registered, then comes coowner or owner:

    - Before the voting -\> he swaps with proxy

    - after the voting has started -\> the proxy votes till the end

8.  A person has arrived before the voting has started, the flat is not taken -\> registered, votes from the current question

**Rules, the story relies on:**

- 1 flat = 1 vote

- Priorities: owner (who registered first) \> coowner \> proxy

- The attorney agreement is individual for each meeting, approved beforehand; one other flat at most

- Quorum: at least 50% of flats are registered before the the first question is opened, otherwise meeting is cancelled

- Snapshot freezes, later changes does not influence or change it

**Simultaneous actions:**

- Two coowners (or proxies) are registered for the same flat at the same time - only one may pass

**Tables:** eligible_voters, proxies, registrations, meetings (+ people, apartments).

**The start of voting (after registrations)**

1.  Secretary counts flats from the snapshot that are eligible for voting (have active registration)

2.  \>= 50% -\> meeting gets the “active” status, Secretary opens a first question

3.  \<50% -\> meeting gets the “cancelled” status

**What can go wrong**

1.  No quorum -\> cancelled meeting

2.  Attempt to open a question when the meeting are not yet “active” or there is another “open” question -\> refusal

### **User Story 4. Voting (making a vote)**

As a secretary, I want to register a vote of the flat for a question, in order to in future count the votes and make a decision on the question

**Prerequisites:**

- meeting is “active” (Quorum)

- Question is “Open”

- A member is eligible (registered)

**Steps:**

1.  A member rasies a hand (“for”, “against” or “abstained”)

2.  Secretary checks if the member is eligible

3.  Secretary checks the flat member is voting for

4.  Secretary locks the question and checks if it is “Open”

5.  Secretary checks if the flat (which is voting) have not yet given any votes

6.  Record the votes: meeting, Question_no, flat, who voted, vote, status, time of vote

**Result:**

- New active vote appeared in the base, regarding certain question

**What can go wrong:**

1.  Vote with no registration -\> schema refusal (FK registration)

2.  Vote from anulled proxy -\> refusal

3.  Second active vote from the same flat on the same question -\> schema refusal (UNIQUE (meeting, question, flat)) the voice can be changed only after correction (User story 5)

4.  Vote for not yet “Open” question -\> refusal

5.  Unallowed vote variants -\> schema refusal (CHECK: “for”, “against”, “abstain”)

**Rules, story relies on:**

- Who is late, votes since the current opened question and further

- 1 flat = 1 active vote for one question; Votes are not deleted, but anulled

- Did not vote = no vote record

- Owner or proxy who started voting votes till the end of the meeting

**Simultaneous actions:**

- Two secretaries put a vote for the same flat for the same question at the same time -\> only first passes

- Secretary puts a vote, other closes a question at the same time -\> vote initially locks the question row, close waits. If the close process started first, answer waits

**Tables:** registrations, agenda_items, votes.

## **User Story 5. Changing a vote before the agenda item is closed**

As a secretary,I want to change a previous vote for an apartment on an open agenda item at the participant's request, so that the correct choice is included in the count, and the history of the change remains in the database.

### **Preconditions:**

- The participant has an active registration for this apartment at this meeting.

- The agenda item has the status "open".

- There is already an active vote for this apartment on this agenda item.

### **Steps (all in one transaction):**

1.  The participant asks to change their vote (e.g., from "abstain" to "for").

2.  The secretary locks the agenda item row and verifies that it is open.

3.  The secretary verifies that the participant has an active registration specifically for this apartment.

4.  The secretary verifies that the new choice is different from the current active vote.

5.  First, the old vote receives the status "cancelled".

6.  Then, a new vote is added with the status "active" and the timestamp of submission.

7.  COMMIT. If any step fails \> ROLLBACK, and the old vote remains active.

### **Concurrent actions:**

T1 changes the vote, T2 closes the agenda item. The rule "the result matches the votes at the time of closing" is at risk. Both transactions initially lock the agenda item row (SELECT ... FOR UPDATE):

- change is first \> closing waits and counts the new vote;

- closing is first \> change waits, sees "closed", and is rejected.

### **Result:**

- A new vote for this apartment is recorded in the database.

- The status of the previous vote is changed to "cancelled".

### **What can go wrong:**

- The agenda item is already closed for voting \> rejection.

- Attempt to change a vote for someone else's apartment \> rejection.

- The participant changes the vote but provides no value \> rejection.

- The participant inputs the previous value or an invalid value \> rejection.

### **Rules the story relies on:**

- For the transparency of the protocol, the old vote is not physically deleted from the database and is not overwritten. Instead, the old record receives the "cancelled" status, and the new vote choice is recorded as a new row (INSERT).

- Changing a vote is allowed exclusively until the agenda item is closed (i.e., while it has the "open" status).

- A vote can only be changed by the person who, at the time of the change, has a current active registration for this apartment at this meeting.

- The rule "1 apartment = 1 vote". During the final calculation of the results, only the single vote for the apartment that remains in the "active" status will be taken into account.

### **Entities:**

- registrations

- votes

- agenda_items

**User Story 6. Closing a question, counting votes and finalizing the protocol**

As the meeting secretary, I want to close voting on a question, count the votes, and after all questions are closed, finalize the protocol, so that the board has a protocol of decisions that shows who voted, and the protocol does not change after an apartment is sold or representative changes.

**Prerequisites:**

-The meeting has the status “in progress” (quorum of at least 50% of apartments from the voting list snapshot was checked).

\- The question we are closing has the status “open”.

-Votes are entered; corrections are possible only before closing.

**Steps:**

1.The secretary chooses the question to close.

2.The secretary locks the question row and checks that the question is “open” and the meeting is “in progress”.

3.The secretary counts active votes “for”, “against”, “abstain” on this question (cancelled votes are not counted; one apartment = one active vote).

4.The secretary finds the decision: “for” \> “against” - accepted; “against” \> “for” - rejected; “for” = “against” - postponed.

5.The secretary saves the result in the question: number of “for”, “against”, “abstain” votes, the decision, who closed it and when; the question gets the status “closed”. Commit

6.After Commit: if there is a next question on the agenda, the secretary opens it(only one open question at a time).

7.After the last question, the secretary checks that all questions of the meeting have the status “closed”.

8.The meeting gets the status “finished” - this means that the protocol is finalized.

**Result:**

-Each question has a saved result: number of votes, decision, who closed it and when.

-All question are “closed”, the meeting is “finished”

-The result does not change, even after apartments are sold or representatives change

**What can go wrong:**

1.The question is already closed - refuse.

2.The question is still "planned" (not opened) - refuse.

3.The meeting is cancelled or already finished - refuse.

4.Finalizing when not all questions are closed - refuse.

5.Trying to change a vote or a result after the question is closed or protocol is finalized - refuse

6\. An error while saving the result - rollback; the question stays “open”, the result is not saved.

**Rules the story is based on:**

\- 1 apartment = 1 active vote on a question

\- "Did not vote" = there is no vote record;

\- Threshold: "for" \> "against" - accepted; "against" \> "for" - rejected; equal - postponed .

\- The voting list is fixed for this meeting.

\- Only one question can be open at a time.

\- All agenda questions must be discussed at this meeting.

\- Votes can be corrected only while the question is "open".

\- The secretary closes questions and finalizes the protocol.

\- We do not delete or overwrite anything: the result is saved once, when the question is closed.

**Concurrent actions:**

\- T1 corrects a vote while T2 closes the question. Rule at risk, the result must match the votes at closing time. Protection: both lock the question row first.The first one wins, the second waits: if the correction is first, it is counted;if closing is first, the correction sees "closed" and is rejected.

\- Two secretaries close the same question at once: the second waits, then sees "closed" and is refused. Only one result is saved.

**Tables:**

- agenda_items.

- votes.

- meetings.
