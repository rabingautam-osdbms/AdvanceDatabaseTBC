# PostgreSQL from zero

A lecture (51 slides) for students who are new to PostgreSQL and already know basic MySQL.
It explains what PostgreSQL is and why many teams choose it over MySQL, sets it up with
DBeaver (most students' client) or psql, shows where it differs from MySQL, then teaches
**views, materialized views, functions, stored procedures and triggers** with real jobs on a
small bookshop database. The practice part uses a second, much bigger database so queries have
real work to do. Every practice question has its answer on a slide.

Every result, error message and "rows affected" line on the slides is real output: PostgreSQL 15
for the PostgreSQL side, a MySQL server for the MySQL side.

| File | What it is |
|---|---|
| `index.html` | The slides. Open in a browser; it works offline. Keys: **← →** move, **Esc** overview, **F** full screen |
| `sajilo_books_pg.sql` | **Demo database** `sajilo_books` (PostgreSQL only): a small fictional bookshop chain with 4 branches, 11 staff, 12 books, 10 members and 21 orders. Small enough to check every result by eye. Part 4 and the "your turn" tasks use it |
| `objects_demo_pg.sql` | Every view, materialized view, function, procedure and trigger from the slides, in slide order, plus the answers to the 4 "your turn" tasks |
| `pustak_bhandar_pg.sql` | **Practice database** `pustak_bhandar` (PostgreSQL only, 2.5 MB): a bigger fictional chain with 12 tables and about 58,800 rows: 13 branches, 500 books, 150 authors, 2,500 members, 13,706 orders (Jan 2024 to 7 Dec 2026), 23,022 order lines, 13,394 payments and 2,223 reviews. The 16 practice questions are at the end of the file |
| `pustak_bhandar_answers.sql` | A model answer for each of the 16 practice questions, with the real output underneath |
| `practice_answers.sql` | Bonus: 12 extra questions on the small `sajilo_books` database (they are also at the end of `sajilo_books_pg.sql`), with answers and output |
| `assets/`, `lib/` | Styles and slide engine. Keep them next to `index.html` |

## What the slides cover
1. Title and roadmap
2. **Part 1 · Meet PostgreSQL**: what it is (with a restaurant analogy), key words in plain
   English, what PostgreSQL gives you that MySQL does not, where it is used in the real world
   and when MySQL is still fine
3. **Part 2 · Set up**: install; connect with DBeaver; running function and trigger blocks in
   DBeaver (select the whole `$$` block, Output panel for NOTICEs, where objects appear in the
   Database Navigator); psql as a backup
4. **Part 3 · Coming from MySQL**: what stays and what changes, the DDL words that change, one
   table in both dialects, same query with different answers, five first-hour errors,
   RETURNING and a ROLLBACK that undoes CREATE TABLE
5. **Part 4 · Make the database work for you** (on Sajilo Books): first queries; the five objects
   at a glance; views (shelf list, hiding salaries); materialized views (monthly sales dashboard,
   stale vs REFRESH, CONCURRENTLY, nightly schedule); view vs materialized view; functions
   (member discount); stored procedures (stock transfer); function vs procedure; triggers
   (price audit log, a BEFORE trigger at the till); all together (a checkout procedure)
6. **Part 5 · Practice, with answers**: meet Pustak Bhandar; 16 questions in four levels
   (warm-up · JOIN and GROUP BY · subqueries, CTEs and window functions · PostgreSQL tools) and
   6 answer slides; 4 "your turn" tasks on Sajilo Books and 2 answer slides; a 10-question
   clickable quiz, beginner FAQ, a one-page cheat sheet

## Install and connect
- **Windows**: the installer from postgresql.org/download/windows. Keep port 5432, set a password
  for the `postgres` user and write it down, keep pgAdmin 4 and Command Line Tools.
- **macOS**: Postgres.app, or `brew install postgresql@17` then `brew services start postgresql@17`.
- **Linux (Ubuntu)**: `sudo apt install postgresql`, then `sudo -u postgres psql`.
- **DBeaver Community** (dbeaver.io/download) connects to both MySQL and PostgreSQL.

> **SQLyog cannot connect to PostgreSQL**: it works with MySQL and MariaDB only.
> Use **DBeaver** (free, connects to both) or **pgAdmin**.

## Load the two databases
Each file goes into its own database: `sajilo_books_pg.sql` into `sajilo_books`,
`pustak_bhandar_pg.sql` into `pustak_bhandar`.

**DBeaver**: New Database Connection → PostgreSQL (host `localhost`, port `5432`, user `postgres`)
→ right-click Databases → Create New Database `sajilo_books` → open `sajilo_books_pg.sql` in a SQL
editor connected to it → Execute SQL Script (Alt+X). Repeat with `pustak_bhandar` and
`pustak_bhandar_pg.sql` (it takes a few seconds).

**psql**
```
psql -U postgres -h localhost
CREATE DATABASE sajilo_books;
CREATE DATABASE pustak_bhandar;
\c sajilo_books
\i C:/Users/you/Downloads/sajilo_books_pg.sql
\c pustak_bhandar
\i C:/Users/you/Downloads/pustak_bhandar_pg.sql
```
or in one line each:
```
psql -U postgres -h localhost -d sajilo_books   -f sajilo_books_pg.sql
psql -U postgres -h localhost -d pustak_bhandar -f pustak_bhandar_pg.sql
```

At the end each file prints the row count of every table; compare it with the Sajilo Books and
Pustak Bhandar slides. `pustak_bhandar_pg.sql` checks the database name first: run in the wrong
database it stops with an error and drops nothing.

## Practise
- **16 practice questions on Pustak Bhandar**: on the slides and at the end of
  `pustak_bhandar_pg.sql`, in four levels from one-table warm-ups to views, materialized views,
  functions and transactions. Try each one first, then compare with the answer slides or
  `pustak_bhandar_answers.sql`. Different SQL can also be right: compare the rows. Questions
  13–15 create objects and 16 changes data inside a transaction, then rolls it back; run
  `pustak_bhandar_pg.sql` again any time to reset. The data is fictional but deliberately untidy:
  walk-in orders have no member, online orders have no cashier, a festival sale lowers some
  prices, one branch has no orders yet, one genre has no books, and one data mistake is hidden
  for question 10 to find.
- **Bonus**: 12 more questions on the small `sajilo_books` database, answered in
  `practice_answers.sql` (questions 9 and 10 change data: run `sajilo_books_pg.sql` again to
  reset).
- **Views, materialized views, functions, procedures and triggers**: load a fresh
  `sajilo_books_pg.sql`, then run `objects_demo_pg.sql` top to bottom (Alt+X in DBeaver with
  auto-commit on, or `\i` in psql). Four statements fail on purpose to show errors; choose
  "Skip" in DBeaver. The "your turn" answers at the end assume the demos ran first.
