# PostgreSQL from zero

A lecture (91 slides) for students who are new to PostgreSQL and already know basic MySQL.
It explains what PostgreSQL is and why many teams choose it over MySQL, sets it up with
DBeaver (most students' client) or psql, shows where it differs from MySQL, then teaches
**views, materialized views, functions, stored procedures and triggers**, then **JSON, JSONB
and maps (PostGIS)**, with a Docker setup for Mac and Windows.

Everything runs on **one database, `pustak_bhandar`**: a fictional bookshop chain in Nepal.
Every example slide has the same shape: a **question** someone in the shop asks (the owner,
a cashier, the IT team…), the **query** that answers it, the **real output**, and **how the
query works**, step by step. Every practice question has its answer on a slide.

Every result, error message, timing and "rows affected" line on the slides is real output:
PostgreSQL 15 for the PostgreSQL side (PostGIS 3.7 for maps), MySQL 9.6 for the MySQL side.

| File | What it is |
|---|---|
| `index.html` | The slides. Open in a browser; it works offline. Keys: **→** next step, **←** back, **A** show every step on the slide, **Esc** overview, **F** full screen. See "Presenting" below |
| `pustak_bhandar_pg.sql` | **The database** `pustak_bhandar` (PostgreSQL only, 2.5 MB): 12 tables and about 58,800 rows: 13 branches, 500 books, 150 authors, 2,500 members, 13,706 orders (Jan 2024 to 7 Dec 2026), 23,022 order lines, 13,394 payments and 2,223 reviews. Running it again resets everything. The 16 practice questions are at the end of the file |
| `objects_demo_pg.sql` | Every Part 4 example in slide order (parts A to G), each as question + query: reading queries, views, the five view vs materialized view tests, functions, procedures, triggers and the checkout procedure. The answers to the 4 "your turn" tasks are at the end |
| `json_demo_pg.sql` | Every Part 5 JSON example in slide order (J0 to J8): adds `book.details` (JSONB) and `gateway_log` (8,630 payment-gateway replies, kept as json and as jsonb), then reads, searches, indexes, changes and builds JSON. Any PostgreSQL works |
| `gis_demo_pg.sql` | Every Part 5 map example in slide order (M0 to M6): adds branch and member locations and a Ring Road delivery zone, then distances, nearest branch, radius search with a GiST index, inside-the-zone checks, LATERAL and GeoJSON. **Needs PostGIS** (easiest: the `docker` folder) |
| `docker/` | `Dockerfile` + `compose.yaml`: PostgreSQL 15 + PostGIS with `pustak_bhandar` loaded, on port 5433, for Apple-chip Macs, Intel Macs and Windows. Step by step for Mac and Windows: **`docker/DOCKER_SETUP.md`** |
| `pustak_bhandar_answers.sql` | A model answer for each of the 16 practice questions, with the real output underneath |
| `assets/`, `lib/` | Styles and slide engine (`assets/steps.js` does the step-by-step reveal). Keep them next to `index.html` |

## What the slides cover
1. Title and roadmap
2. **Part 1 · Meet PostgreSQL**: what it is (with a restaurant analogy), key words in plain
   English, what PostgreSQL gives you that MySQL does not, where it is used in the real world
   and when MySQL is still fine
3. **Part 2 · Set up**: install; connect with DBeaver; running function and trigger blocks in
   DBeaver (select the whole `$$` block, Output panel for NOTICEs, where objects appear in the
   Database Navigator); psql as a backup; meet Pustak Bhandar (tables, sizes, loading it)
4. **Part 3 · Coming from MySQL**: what stays and what changes, the DDL words that change, one
   `gift_card` table written for both servers, the same query giving different answers on
   MySQL and PostgreSQL (integer division, case-sensitive `=` and `LIKE`, `CONCAT` with NULL,
   `||`, `IFNULL`, `GROUP_CONCAT` vs `STRING_AGG`, date formats), five first-hour errors,
   `RETURNING` and a `ROLLBACK` that undoes `CREATE TABLE`
5. **Part 4 · Make the database work for you**
   - the shop and the people in the questions; reading a query in the order PostgreSQL runs
     it (with the real row count after each step); two shop-floor questions, one per slide
   - the five objects at a glance; views in three slides (branch stock, always live, hiding
     salaries with GRANT)
   - **view vs materialized view, in eight slides**: the same monthly-sales SELECT saved both
     ways, then five measured tests: (1) where the rows live and the disk space (0 bytes vs
     16 kB), (2) how much work each does (`EXPLAIN ANALYZE`: 36,728 rows read in 4 ms vs 36
     rows in 0.007 ms), (3) a new sale: the view shows it at once, the materialized view does
     not, (4) `REFRESH` and `REFRESH … CONCURRENTLY` with its UNIQUE index, (5) writing
     through them and indexing them; a full comparison table; six real decisions at the shop
     and a nightly refresh with pg_cron
   - functions (member discount, then one slide each for SELECT and WHERE); function vs
     procedure; a stored procedure (stock transfer with `FOR UPDATE` and `ON CONFLICT`);
     triggers (price audit log, a BEFORE trigger at the till); all together (one checkout
     `CALL` that uses all five). Each of these jobs has two slides: first the code with a
     line-by-line "How it works", then the test run with its real output
6. **Part 5 · JSON, JSONB and maps**
   - what Part 5 adds to the database; **json vs jsonb** (the same text, a different value, with a
     picture of the stored text next to the parsed tree) and what each one can do;
     reading with `->`, `->>`, `#>>` and three traps; searching with `@>` and `?`, a tag cloud
     with `jsonb_array_elements_text`; a real job in two slides: reconciling payment-gateway
     replies, then refunds and fees;
     **four measured tests** of json vs jsonb (disk 1,638 vs 1,977 kB, reading one key 5.2 vs
     0.75 ms, operators, GIN); three index choices (GIN, `jsonb_path_ops`, an expression index);
     changing JSONB (`jsonb_set`, `-`, `||`); JSON in (`jsonb_to_recordset`) and JSON out
     (`jsonb_build_object`, `jsonb_agg`); json vs jsonb vs MySQL JSON, and when to use JSON
   - maps: points, lines and polygons, longitude first, geometry vs geography; **setting up
     PostGIS with Docker on Mac and Windows**, connecting DBeaver and troubleshooting; distance
     between branches and three classic mistakes; a store locator with `<->`; members within
     2 km with `ST_DWithin`, then making it fast with a GiST index (2.4 ms → 0.34 ms); a
     delivery zone as a polygon, then inside or outside with `ST_Covers`; the nearest branch for
     every order with `LATERAL`, then where to open branch 14; GeoJSON for a web map; a summary
     with five mistakes to avoid
   - **five map pictures drawn from the same coordinates the queries use**: Kalanki's three
     nearest branches, the 285 members inside the 2 km circle around Thamel, the Ring Road
     polygon with members inside and outside, and all 13 branches with the cities far from them
7. **Part 6 · Practice, with answers**: 16 questions in four levels (warm-up · JOIN and
   GROUP BY · subqueries, CTEs and window functions · PostgreSQL tools) and 6 answer slides;
   4 "your turn" tasks (one view, one materialized view, one function, one trigger) and 2
   answer slides; a 10-question clickable quiz, beginner FAQ, a one-page cheat sheet

## Presenting
- **Step by step.** On every slide with a ❓ question, the question shows first. Each **→**
  (or space, or a click on the arrow) shows the next piece: the query, then its output, then
  "How it works" (and the picture, on map slides). Ask the class to predict the output before
  you show it. Answer slides show the questions first and one answer per **→**.
- **A** shows every step on the current slide at once; **←** steps back.
- **Reading at home** with everything visible: open `index.html?steps=off` (add `?steps=off`
  after `index.html` in the address bar). Printing to PDF (`index.html?print-pdf`, then the
  browser's Print → Save as PDF) also shows every step.

## Install and connect
- **Windows**: the installer from postgresql.org/download/windows. Keep port 5432, set a password
  for the `postgres` user and write it down, keep pgAdmin 4 and Command Line Tools.
- **macOS**: Postgres.app, or `brew install postgresql@17` then `brew services start postgresql@17`.
- **Linux (Ubuntu)**: `sudo apt install postgresql`, then `sudo -u postgres psql`.
- **DBeaver Community** (dbeaver.io/download) connects to both MySQL and PostgreSQL.

> **SQLyog cannot connect to PostgreSQL**: it works with MySQL and MariaDB only.
> Use **DBeaver** (free, connects to both) or **pgAdmin**.

## PostGIS with Docker (for the map slides)
Install Docker Desktop, then in the `docker` folder run `docker compose up -d --build`. It gives
PostgreSQL 15 + PostGIS with `pustak_bhandar` already loaded, on port **5433** (your own
PostgreSQL on 5432 is not touched). Connect DBeaver to `localhost`, port `5433`, database
`pustak_bhandar`, user `postgres`, password `postgres`. Every step for Mac and Windows, the
everyday commands and fixes for common errors are in **`docker/DOCKER_SETUP.md`**.

## Load the database
**DBeaver**: New Database Connection → PostgreSQL (host `localhost`, port `5432`, user `postgres`)
→ right-click Databases → Create New Database `pustak_bhandar` → open `pustak_bhandar_pg.sql`
in a SQL editor connected to it → Execute SQL Script (Alt+X). It takes a few seconds.

**psql**
```
psql -U postgres -h localhost
CREATE DATABASE pustak_bhandar;
\c pustak_bhandar
\i C:/Users/you/Downloads/pustak_bhandar_pg.sql
```
or in one line:
```
psql -U postgres -h localhost -d pustak_bhandar -f pustak_bhandar_pg.sql
```

At the end the file prints the row count of every table; compare it with the Pustak Bhandar
slide. It checks the database name first: run in the wrong database it stops with an error and
drops nothing.

## Practise
- **Part 4 examples**: load a fresh `pustak_bhandar_pg.sql`, then run `objects_demo_pg.sql`
  top to bottom (Alt+X in DBeaver with auto-commit on, or `\i` in psql). Eight statements fail
  on purpose to show real errors; choose "Skip" in DBeaver. The file adds orders, moves stock
  and changes prices, and the "your turn" answers at the end assume the earlier parts ran
  first. Timings (`EXPLAIN ANALYZE`, `\timing`) depend on the laptop: compare the view with the
  materialized view, not the exact milliseconds.
- **Part 5 examples**: load a fresh `pustak_bhandar_pg.sql` (the Docker container already has
  one), then run `json_demo_pg.sql` and, on a server with PostGIS, `gis_demo_pg.sql`. Six JSON
  statements and two map statements fail on purpose; choose "Skip" in DBeaver. Both files can
  be run again. Running `pustak_bhandar_pg.sql` again removes everything they added.
- **16 practice questions**: on the slides and at the end of `pustak_bhandar_pg.sql`, in four
  levels from one-table warm-ups to views, materialized views, functions and transactions.
  **Run `pustak_bhandar_pg.sql` again first** if you ran `objects_demo_pg.sql`, so your numbers
  match the answer slides. Try each one, then compare with the answer slides or
  `pustak_bhandar_answers.sql`. Different SQL can also be right: compare the rows. Questions
  13–15 create objects and 16 changes data inside a transaction, then rolls it back. The data
  is fictional but deliberately untidy: walk-in orders have no member, online orders have no
  cashier, a festival sale lowers some prices, one branch has no orders yet, one genre has no
  books, and one data mistake is hidden for question 10 to find.
