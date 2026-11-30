# Part I · Design it, build it, prove it

A lecture of 32 slides with the skills behind **portfolio Task 1**. You practise every method on our
own examples: a shop's bill sheet for the design part, and `sajilo_practice` for the MySQL part. The
slides teach the method, not the portfolio answers: you then repeat each step on the EVS spreadsheet
and the HimalMart database yourself.

Every result table, error message and "rows affected" line on the slides is real output from MySQL
running the code shown.

| File | What it is |
|---|---|
| `index.html` | The slides. Open in a browser. Keys: **← →** move, **Esc** overview, **F** full screen |
| `kirana_demo.sql` | The worked normalisation example as a database (`kirana_demo`): the six 3NF tables of the bill sheet, with data. Used on slides 14 and 27 |
| `PartI_demo.sql` | Every demo query from the slides, in order. Run it one statement at a time (Ctrl+Enter in Workbench). Some statements fail on purpose and are marked `expect ERROR …`; to run the whole file at once use `mysql -u root -p --force < PartI_demo.sql`. It undoes its own changes |
| `assets/`, `lib/` | Styles and slide engine. Keep them next to `index.html` |

## What you can do afterwards (Task 1 map)

| Task 1 | Skill | Slides |
|---|---|---|
| (a) | Read semicolon cells; write 0NF → 1NF → 2NF → 3NF with every table, its key, the rule applied and the dependencies removed | 4 – 10 |
| (b) | Crow's Foot (or Chen / UML) ER diagram with entities, attributes, PK, FK and cardinality; check the design in MySQL | 11 – 14 |
| (c) | Import a large .sql file, count rows with COUNT(*), back up with mysqldump, restore into a new database and prove it matches | 15 – 18 |
| (d) | Find and explain PK, FK, UNIQUE, CHECK, DEFAULT and NOT NULL; build a child table; make CHECK (3819), FK (1452) and parent-delete (1451) errors fire | 19 – 22 |
| (e) | ALTER TABLE, CREATE VIEW, UPDATE by a percentage, a trigger's audit log, DELETE with RESTRICT vs CASCADE, ROLLBACK vs COMMIT, all with before/after evidence | 23 – 28 |
| (f) | "For each" with zero groups kept, top-N with ties, "never did X", count and average per category in a custom order | 29 – 31 |
| Hand-in | Screenshot and caption checklist | 32 |

## Before you start
1. Load `../SajiloBank_Practice_DB.sql` (creates `sajilo_practice`).
2. Load `kirana_demo.sql` (creates `kirana_demo`).
3. Check `SELECT VERSION();` is 8.0.16 or later (CHECK constraints are ignored before that).
