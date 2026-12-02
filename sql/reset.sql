-- Reset: empty all tables and reload the demo data (psql only, because of \i)
TRUNCATE votes, registrations, proxies, eligible_voters, agenda_items,
         meeting_sessions, meetings, locations, ownership, apartments, people
RESTART IDENTITY CASCADE;

\i /project-sql/init/02_demo_data.sql
