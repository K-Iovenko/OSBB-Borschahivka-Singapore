# Contribution record

|Student|Technical responsibility|Submitted artifact or section|Decision and verification|
|-|-|-|-|
|Iovenko Kyrylo||||
|Dmytro Polivko||||
|Tymofii Parfeniuk||||
|Andrii Maksymov||||
|Volodymyr Lisnichenko|US2 proxies and voting-rights snapshot; demo data verification; rules violation tests(proxies and snapshot);Q3 proxy votes share.|sql/scripts/us2\_proxies\_snapshot.sql,sql/queries/rules\_tests.sql (Person 2 block, 4 tests);, Q3 in sql/queries/queries.sql,report/02\_us2\_proxies\_snapshot.md,ai\_logs/lisnichenko.md|Guarded INSERT ... SELECT and UPDATE on proxies with verification date;half-open ownership date boundary (owned\_from <= meeting\_date AND (owned\_to IS NULL OR owned\_to > meeting\_date));atomic transaction for snapshot generation (INSERT INTO eligible\_voters with NOT EXISTS) and downgrading former owners' confirmed proxies to unconfirmed; Q3 uses LEFT JOIN on composite (meeting\_no, apartment\_no, person\_id) with active filter in ON and NULLIF/COALESCE for division-by-zero safety. Verified: all US2 blocks executed on clean demo DB via Docker; meeting 2 snapshot produced exactly 7 eligible voters;rules tests cleanly hit 23505, 23514,23503; Q3 returned 25.0% for meeting 3 and 0.0% for meetings 1, 2, and 4|



