# Advanced Databases · SQL for a bank (SajiloBank)

Slides, SQL scripts and lab workbooks for the SQL classes of Advanced Databases (UFCFU3-15-3).
"SajiloBank" is a fictional bank: every customer, number and phone number in it is made up.

## Start here
1. Get the files: on GitHub click **Code → Download ZIP** and unzip it (or `git clone` the repository).
2. Open `index.html` in a browser (Chrome, Edge, Firefox or Safari). It works offline; no server is needed.
   Keys: **← →** previous / next slide · **Esc** overview of all slides · **F** full screen.
3. Install **MySQL 8.0.16 or newer** (older versions ignore CHECK rules) and a client:
   MySQL Workbench, DBeaver Community or SQLyog. Then load the databases (below).

## What is in this folder
| File | What it is |
|---|---|
| `index.html` | **The slides (146)**: the SQL languages, building the bank with DDL, inserting and changing data, every WHERE operator, LIKE (`%` and `_`) with a short REGEXP part, every JOIN type, GROUP BY, subqueries, views and production habits. Six labs, practice questions and answers |
| `Nov18_SajiloBank_Complete_Queries.txt` | **Every query from the slides**, from CREATE DATABASE to backup, with comments. The labs name its SECTION numbers |
| `Nov18_Lab_sajilo_bank.sql` | **Upload-ready lab script** for SQLyog / DBeaver: tables, data, practice queries and views in one go |
| `Nov18_SajiloBank_extras_admin.sql` | Optional, run **after** the lab script with an admin account: users and roles, a transfer procedure, an audit trigger |
| `SajiloBank_Practice_DB.sql` | **Bigger practice database** `sajilo_practice`: 1,200 customers, 1,390 accounts, 21,002 transactions, plus loans, cards and employees |
| `SajiloBank_Practice_Questions.txt` | **42 DQL / JOIN questions** on `sajilo_practice`, with model answers and expected row counts |
| `SajiloBank_SQL_Lab_2hr.docx` | **2-hour lab workbook** (Word): 70 tasks from easy to hard on `sajilo_practice`, each with the answer, the real output and how the output came. Ends with interview questions, an error table and a cheat sheet |
| `SajiloBank_Practice_SQL_Languages_QA.docx` | **Workbook** (Word): 74 questions with answers and real results for DDL, DML, DQL, DCL and TCL, a "which family?" exercise, theory questions, an error table and a cheat sheet |
| `part-I/` | **Part I lecture** for portfolio Task 1: normalisation, ER diagrams, import and backup, constraints, DDL / DML / TCL with evidence, report queries. Open `part-I/index.html`; see `part-I/README.md` |
| `assets/`, `lib/` | Styles and slide engine. Keep them next to `index.html` |

The passwords inside the scripts are for the lab only. Never reuse them anywhere else.

## Load the databases
### `sajilo_practice` (for the workbooks and practice questions)
The script creates its own database, so just run it:
- **Workbench**: Server → Data Import → Import from Self-Contained File → `SajiloBank_Practice_DB.sql` → Start Import
  (or File → Open SQL Script, then ⚡ Execute).
- **DBeaver / SQLyog**: open the file and run it as a script.
- **Command line**: `mysql -u root -p < SajiloBank_Practice_DB.sql`
  (Windows PowerShell: `cmd /c "mysql -u root -p < SajiloBank_Practice_DB.sql"`).

It is safe to run again: it drops and rebuilds its ten tables with the original data. Do that after any lab that changes data.

### The class bank (for the slides and labs)
1. Create an **empty** database with any name and make it the active one:
   `CREATE DATABASE my_bank CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
   (SQLyog: select it in the left panel. DBeaver: double-click it so it is bold.)
2. Open `Nov18_Lab_sajilo_bank.sql` and run it as a **script** (DBeaver: Alt+X, SQLyog: Execute SQL Script).
   It runs in the active database and is safe to run again.
3. Optional (admin account): run `Nov18_SajiloBank_extras_admin.sql` in the same database.

`Nov18_SajiloBank_Complete_Queries.txt` creates its own database called `sajilo_bank` instead:
`mysql -u root -p < Nov18_SajiloBank_Complete_Queries.txt`, or read it next to the slides.

## Slide types
- **📖 THEORY**: dark blue slide with a grey tag. Read the idea and the real MySQL output.
- **🧪 LAB**: green slide with a bright green tag. Open MySQL and type.
  Each lab starts with a "lab intro" slide (goal, steps, done when).

## Suggested order
1. `index.html` with its six labs (keep the class bank loaded).
2. `SajiloBank_SQL_Lab_2hr.docx`, then `SajiloBank_Practice_Questions.txt` and `SajiloBank_Practice_SQL_Languages_QA.docx` on `sajilo_practice`.
   Try every task first, then compare with the answer.
3. `part-I/` before you start portfolio Task 1.
