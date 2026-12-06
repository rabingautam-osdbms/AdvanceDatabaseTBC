# PostgreSQL · Same SQL, new server

A short lecture (12 slides) for students who already know MySQL. It shows how to install
PostgreSQL, connect from the terminal (`psql`) and from DBeaver, where PostgreSQL differs from
the MySQL used in the earlier lectures, and a small practice database to try it on.

Every result, error message and "rows affected" line on the slides is real output: PostgreSQL 15
for the PostgreSQL side, a MySQL server for the MySQL side.

| File | What it is |
|---|---|
| `index.html` | The slides. Open in a browser; it works offline. Keys: **← →** move, **Esc** overview, **F** full screen |
| `sajilo_books_pg.sql` | **Practice database** (PostgreSQL only): a small fictional bookshop chain with 4 branches, 11 staff, 12 books, 10 members and 21 orders. The 12 practice questions are at the end of the file |
| `practice_answers.sql` | A model answer for each practice question, with the real output underneath |
| `assets/`, `lib/` | Styles and slide engine. Keep them next to `index.html` |

## What the slides cover
1. Title
2. What stays the same and what changes (ports, users, tools)
3. Install PostgreSQL on Windows, macOS or Linux
4. The terminal: `psql`, and the MySQL command each `\` command replaces
5. DBeaver: connect, create the database, run the file
6. Creating tables: the words that change (IDENTITY, ENUM types, BOOLEAN, quotes …)
7. One table written for each server
8. Same query, different answer (7 / 2, text comparison, ILIKE, CONCAT, IFNULL …)
9. Five errors MySQL habits cause in PostgreSQL
10. Three things PostgreSQL adds: FULL OUTER JOIN, RETURNING, and a ROLLBACK that undoes CREATE TABLE
11. The practice database
12. Twelve practice questions

## Install and connect
- **Windows**: the installer from postgresql.org/download/windows. Keep port 5432, set a password
  for the `postgres` user and write it down, keep pgAdmin 4 and Command Line Tools.
- **macOS**: Postgres.app, or `brew install postgresql@17` then `brew services start postgresql@17`.
- **Linux (Ubuntu)**: `sudo apt install postgresql`, then `sudo -u postgres psql`.

> **SQLyog cannot connect to PostgreSQL**: it works with MySQL and MariaDB only.
> Use **DBeaver** (free, connects to both) or **pgAdmin**.

## Load the practice database
**psql**
```
psql -U postgres -h localhost
CREATE DATABASE sajilo_books;
\c sajilo_books
\i C:/Users/you/Downloads/sajilo_books_pg.sql
```
or in one line: `psql -U postgres -h localhost -d sajilo_books -f sajilo_books_pg.sql`

**DBeaver**: New Database Connection → PostgreSQL (host `localhost`, port `5432`, user `postgres`)
→ right-click Databases → Create New Database `sajilo_books` → open `sajilo_books_pg.sql` in a SQL
editor connected to it → Execute SQL Script (Alt+X).

At the end the file prints the row count of every table; compare it with slide 11.

## Practise
The 12 questions are on slide 12 and at the end of `sajilo_books_pg.sql`. Try each one first,
then compare with `practice_answers.sql`. Different SQL can also be right: compare the rows.
Questions 9 and 10 change data on purpose: run `sajilo_books_pg.sql` again to reset everything.
