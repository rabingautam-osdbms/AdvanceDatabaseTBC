# MongoDB from zero

Slides for students who have **never used MongoDB**. There are two classes. Open the file in a
browser; it works without internet.

| Class | Open | What you learn |
|---|---|---|
| **1 · Start here** | `index.html` (47 slides) | What JSON is, what BSON is, what MongoDB is, installing it on **Windows or Mac**, using **MongoDB Compass**, and CRUD |
| **2 · Real data** | `class2.html` (34 slides) | SQL vs NoSQL with **MySQL, PostgreSQL and MongoDB**, importing **100,000 orders** from a CSV file, queries, reports and indexes |

**Keys:** → next step · ← back · **A** show everything on the slide · **Esc** overview · **F** full
screen · click a picture to enlarge it.

## Install MongoDB: where to look
Read only the slides for your computer (Class 1).

| You have | Slides |
|---|---|
| Everybody: what to check first | 21 |
| 🪟 Windows | 22, 23, 24, 25 |
| 🍎 Mac | 26, 27, 28 |
| Everybody: open Compass and connect | 29 |
| Something went wrong | 30 |

Short version for a Mac (type one line, wait, then the next):

```bash
brew tap mongodb/brew
```
```bash
brew trust mongodb/brew
```
```bash
brew update
```
```bash
brew install mongodb-community
```
```bash
brew services start mongodb-community
```
```bash
brew install --cask mongodb-compass
```

Short version for Windows: go to `mongodb.com/try/download/community`, download the **msi**, choose
**Complete**, keep **Install MongoD as a Service** ticked, keep **Install MongoDB Compass** ticked.

Then open Compass, click **Add new connection**, keep `mongodb://localhost:27017`, and click
**Save & Connect**.

## Class 1 · `index.html`
1. **JSON and BSON**: what JSON is, piece by piece, the six kinds of value, an example that grows,
   a SQL table turned into JSON, JSON on real websites, five common mistakes, 🩺 *JSON doctor*
   (type JSON and it is checked as you type), BSON and its real bytes, 🧠 quiz
2. **Meet MongoDB**: what it is, four words to know, one student stored two ways, who uses it
3. **Install**: Windows, Mac, connecting, and fixing problems
4. **Compass and CRUD**: the Compass screen, your first database, then Create, Read, Update and
   Delete, each one by **clicking in Compass** and by **typing in the shell**.
   🎮 *C, R, U or D?* · 🧪 six small tasks · 🏆 final quiz · a one-slide summary

## Class 2 · `class2.html`
1. **SQL vs NoSQL**: row vs document, the big differences, the same question in three databases,
   adding a field nobody planned, embed or reference, which one to choose. 🎮 *SQL or NoSQL?*
2. **Load the data**: import with Compass or `mongoimport`, clean it, and explore it in Compass
3. **Ask questions**: SQL → MongoDB cards, `find()`, dates, missing fields, lists, changing many
   documents at once. 🎯 *Guess the count* · 🧠 quiz
4. **Reports and speed**: the aggregation pipeline, `$lookup`, indexes. 📊 class poll
5. **Practice**: 🎉 *Myth or fact*, 8 questions with answers, 🏆 final quiz, a one-slide cheat sheet

The data is **Khaja Express**, a made-up food-delivery app in Nepal: 100,000 orders
(Jan 2025 to Nov 2026) from 48 restaurants in 8 cities. Every name in it is invented.

## Files
| File | What it is |
|---|---|
| `students_crud.js` | Every command of Class 1, in order |
| `khaja_queries.js` | Every command of Class 2, in order |
| `data/orders.csv` | The big file: 100,000 orders, 19 columns, 16.7 MB |
| `data/restaurants.json` | 48 restaurants, with lists and boxes inside |
| `sql/1_create_tables.sql` | The same data as SQL tables, for MySQL and PostgreSQL |
| `sql/2_load_mysql.sql` · `sql/2_load_postgresql.sql` | Load `data/orders.csv` into each database |
| `sql/3_compare_queries.sql` | The Class 2 questions in SQL, with answers in comments |
| `assets/`, `lib/` | Pictures, styles and the slide player. Keep them next to the slides |

**To run the commands:** in Compass click **Open MongoDB shell**, then paste one block at a time.

**To load the big file by typing** (or use Compass: Class 2, slide 13), open a terminal in this folder:

```bash
mongoimport --db khaja_express --collection orders --type csv --headerline --ignoreBlanks --file data/orders.csv
```
```bash
mongoimport --db khaja_express --collection restaurants --jsonArray --file data/restaurants.json
```

Then run the clean-up block near the top of `khaja_queries.js` once. It is safe to run it again.

**MySQL or PostgreSQL** (only for the comparison): make an empty database called `khaja_express`, run
`sql/1_create_tables.sql`, then from this folder run the matching `sql/2_load_…` file. MySQL needs
`--local-infile=1` when you start its client.

## Good to know
- Outputs and error messages are real, from **MongoDB 9.0.2**, **MySQL** and **PostgreSQL 17**. Your
  `_id` values and milliseconds will be different. The counts and totals should be the same.
- The websites change their look from time to time. Follow the words on the buttons, not the exact
  place in the picture. The website pictures were taken in December 2026.
- The Windows installer pictures show version 8.0. MongoDB's own 9.0 guide lists the same steps.
- MongoDB stores dates in **UTC**. Nepal is UTC+5:45, so use `timezone: "Asia/Kathmandu"` in reports.
- Compass finds dates and true/false by itself when it imports a CSV. `mongoimport` leaves them as
  text. The clean-up block fixes both.
- `find()` in the shell shows 20 documents at a time. Type `it` for more.

## Picture credits
- Windows installer steps: Arham Rumi, "MongoDB Installation on Windows (Your 2024 Guide)",
  https://dev.to/arhamrumi/mongodb-installation-on-windows-your-2024-guide-4p4m
- Website pictures: json.org, bsonspec.org, jsonplaceholder.typicode.com, brew.sh,
  db-engines.com/en/ranking, mongodb.com
- MongoDB Compass pictures: taken for these slides, with Compass 1.53.4

The pictures belong to their owners and are used here for teaching. MongoDB and Compass are
trademarks of MongoDB, Inc.

## Where the facts come from
- Install on Windows: https://www.mongodb.com/docs/manual/administration/install-community-windows/
- Install on macOS: https://www.mongodb.com/docs/manual/tutorial/install-mongodb-on-os-x/
- JSON: https://www.json.org · BSON: https://bsonspec.org
- Import and export in Compass: https://www.mongodb.com/docs/compass/current/import-export/
- Database ranking: https://db-engines.com/en/ranking (December 2026)
- Who uses MongoDB: https://www.mongodb.com/solutions/customer-case-studies
