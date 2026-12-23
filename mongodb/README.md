# MongoDB from zero

Slides for students who have **never used MongoDB**. There are two classes. Open the file in a
browser; it works without internet.

| Class | Open | What you learn |
|---|---|---|
| **1 · Start here** | `index.html` (47 slides) | What JSON is, what BSON is, what MongoDB is, installing it on **Windows or Mac**, using **MongoDB Compass**, and CRUD |
| **2 · Real data** | `class2.html` (64 slides) | Six big **CSV files** (316,200 rows), creating a **database and collections**, **importing** (Compass and `mongoimport`, Windows and Mac), **CRUD** on the real collections, 30+ questions answered in the **Compass filter boxes**, the **Compass shell** and **mongosh**, and **.js files** |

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

## Class 2: where to look
The 🪟 Windows and 🍎 Mac steps are side by side on the same slide.

| You want to | Slides |
|---|---|
| Meet the six CSV files and see how they link | 4, 5 |
| What a CSV file is, common mistakes (🩺 *CSV doctor*) | 6, 7 |
| Create the database and the six collections: clicking in Compass · typing in the shell | 10–12 · 13 |
| Import a CSV by clicking in Compass (the same on Windows and Mac) | 16, 17, 18 |
| 🪟 Windows: install the two typing tools (mongosh and Database Tools) | 19, 20 |
| Open a terminal in the right folder | 21 |
| Import all six files by typing (`import_all`) and fix the types | 22, 23 |
| Check that everything arrived | 24 |
| CRUD on the real collections, with the same steps in Compass | 26–43 |
| Practice CRUD · CRUD quiz | 44 · 45 |
| Ask questions: Compass boxes, Compass shell, mongosh | 47–49 |
| Questions by level, detective, guess the count, Schema tab | 50–57 |
| Practice questions | 58 |
| Run a .js file: paste it in Compass, or 🪟 / 🍎 with mongosh · three rules | 61 · 62 |

### Load the data
Make the database and the collections first (slides 10–13). Then choose **one** way:

- **A · Compass** (slides 16–18): open each empty collection, click **Import data**, choose the
  file with the same name from `data/`, check the types, click **Import** once. Compass makes
  dates and true/false by itself. Importing a file twice gives double the documents: if that
  happens, drop the collection and import once.
- **B · Typing** (slide 22): open a terminal in this folder and type one line.
  ```bash
  sh import_all.sh
  ```
  On Windows, in **Command Prompt**:
  ```bash
  import_all.bat
  ```
  It runs `mongoimport` for each file with `--drop` (so running it again is safe), then
  `fix_types.js`, which turns the text dates and true/false into real dates and booleans, and
  prints the counts.

Either way you should have: customers 50,000 · restaurants 400 · dishes 3,214 · riders 1,200 ·
orders 200,000 · reviews 61,386.

### Run a .js file: three ways
Open a terminal **in this folder** first (slide 21).

1. **Paste it in Compass** (always works): open the file in Notepad, TextEdit or VS Code, copy
   everything, click **Open MongoDB shell** in Compass, delete what is already typed there, paste,
   press Enter.
2. See the answer of **every** command:
   ```bash
   mongosh < khaja_queries.js
   ```
   On Windows this works in **Command Prompt**, not in PowerShell. In PowerShell use
   `Get-Content khaja_queries.js | mongosh`.
3. Run it quietly. Only the `print(...)` lines show:
   ```bash
   mongosh --file fix_types.js
   ```

In a .js file write `use("khaja_express")` with brackets and quotes, not `use khaja_express`.

**Windows:** `mongosh` and `mongoimport` are two separate free downloads, each with an **msi**
installer: https://www.mongodb.com/try/download/shell and
https://www.mongodb.com/try/download/database-tools (choose the Windows platform and change the
package from zip to msi). Then add `C:\Program Files\MongoDB\Tools\100\bin` (check the number in
File Explorer) to **Path** in the environment variables, and open a new Command Prompt.
**Mac:** Homebrew installed both with MongoDB. If not: `brew install mongosh` and
`brew install mongodb-database-tools`.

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
Slide 2 is a map: click a part to jump to it.

1. **Meet the data** (slides 3–7): six CSV files of a food app, how an order points to a customer,
   a restaurant and a rider, what a CSV file is. 🩺 *CSV doctor*
2. **Create the database** (8–13): `khaja_express` and six collections, by clicking in Compass and
   with `createCollection` in the shell
3. **Import the files** (14–24): Compass Import, or `import_all` with `mongoimport` on Windows and
   Mac, why `fix_types.js` is needed, and counting every collection
4. **CRUD on real data** (25–45): one story — sign up as customer 50001, add two dishes, order,
   the rider picks it up, delivered, cashback, price rise, a Tihar offer, a review — then delete
   what you made and put everything back. Every step has the command, the real output and often
   the same step in Compass. 🧰 update toolbox · 🔧 three mistakes · 🧪 8 practice tasks · 🧠 quiz
5. **Query playground** (46–58): every question three ways — the Compass Filter / Project / Sort /
   Limit boxes, the shell inside Compass, mongosh — in four levels. 📡 live board · 🕵️ detective ·
   🎯 *Guess the count* · 📊 Schema tab · 🧪 8 practice questions
6. **.js files** (59–62): what a .js file is, paste it or run it with mongosh, three rules
7. **The end** (63–64): cheat sheet, 🏆 final quiz

The data is **Khaja Express**, a made-up food-delivery app in 8 cities of Nepal: 50,000 customers,
400 restaurants, 3,214 dishes, 1,200 riders, 200,000 orders (1 January 2025 to 21 December 2026)
and 61,386 reviews. Every name is invented, every email ends in `@example.com`, and there are no
phone numbers.

## Files
| File | What it is |
|---|---|
| `students_crud.js` | Every command of Class 1, in order |
| `data/customers.csv` | 50,000 customers · 4.5 MB |
| `data/restaurants.csv` | 400 restaurants · 31 KB |
| `data/dishes.csv` | 3,214 dishes · 137 KB |
| `data/riders.csv` | 1,200 riders · 63 KB |
| `data/orders.csv` | 200,000 orders · 16.7 MB |
| `data/reviews.csv` | 61,386 reviews · 4.3 MB |
| `import_all.sh` · `import_all.bat` | Import all six files with `mongoimport` (Mac · Windows), then run `fix_types.js` |
| `fix_types.js` | After `mongoimport` only: text dates → dates, "true"/"false" → booleans. Safe to run twice |
| `khaja_crud.js` | Class 2, Part 4: every CRUD command in order. It changes the data and then puts it back, so run the whole file |
| `khaja_queries.js` | Class 2, Part 5: every question, with the answer in a comment. It only reads |
| `assets/`, `lib/` | Pictures, styles and the slide player. Keep them next to the slides |

**To run the commands:** in Compass click **Open MongoDB shell**, then paste one block at a time.
Or run a whole file (see *Run a .js file: three ways* above).

## Good to know
- Outputs and error messages are real, from **MongoDB 9.0.2**, **mongosh 2.13.0**, **mongoimport
  100.16.1** and **Compass 1.53.4**. Your `_id` values will be different. The counts and the
  lists should be the same.
- Both ways of importing (Compass, and `import_all` + `fix_types.js`) were tried, and every
  question in Part 5 gave the same answer after each of them.
- Part 4 changes the collections and then puts them back. If something went wrong on the way,
  run `import_all` again (it starts fresh with `--drop`), or in Compass drop the collection and
  import its file again. Then Part 5 gives the same numbers as the slides.
- They were made on a Mac. The Windows steps follow MongoDB's own guides and the Windows download
  pages, but they were **not tried on a Windows PC**, and neither was `import_all.bat`. Commands
  like `mongosh --file` and `mongoimport` are the same on both.
- The websites change their look from time to time. Follow the words on the buttons, not the exact
  place in the picture. The website pictures were taken in December 2026.
- The Windows installer pictures show version 8.0. MongoDB's own 9.0 guide lists the same steps.
- MongoDB stores dates in **UTC**. Nepal is UTC+5:45: an order at 00:35 on 1 January 2025 in Nepal
  is stored as `2024-12-31T18:50:00Z`. Write `+05:45` in `ISODate(...)` to ask in Nepal time.
- The Compass **Schema** tab looks at a sample of 1,000 documents, so its smallest and biggest
  values can differ from the real ones.
- `find()` in the shell shows 20 documents at a time. Type `it` for more.

## Picture credits
- Windows installer steps: Arham Rumi, "MongoDB Installation on Windows (Your 2024 Guide)",
  https://dev.to/arhamrumi/mongodb-installation-on-windows-your-2024-guide-4p4m
- Website pictures: json.org, bsonspec.org, jsonplaceholder.typicode.com, brew.sh,
  db-engines.com/en/ranking, mongodb.com
- MongoDB Compass pictures: taken for these slides, with Compass 1.53.4 and the Khaja Express data
- Windows download pages for mongosh and the Database Tools: mongodb.com, December 2026

The pictures belong to their owners and are used here for teaching. MongoDB and Compass are
trademarks of MongoDB, Inc.

## Where the facts come from
- Install on Windows: https://www.mongodb.com/docs/manual/administration/install-community-windows/
- Install on macOS: https://www.mongodb.com/docs/manual/tutorial/install-mongodb-on-os-x/
- JSON: https://www.json.org · BSON: https://bsonspec.org
- Import and export in Compass: https://www.mongodb.com/docs/compass/current/import-export/
- Install mongosh: https://www.mongodb.com/docs/mongodb-shell/install/
- Install the Database Tools: https://www.mongodb.com/docs/database-tools/installation/
- mongoimport: https://www.mongodb.com/docs/database-tools/mongoimport/
- Run .js files with mongosh: https://www.mongodb.com/docs/mongodb-shell/write-scripts/
- Database ranking: https://db-engines.com/en/ranking (December 2026)
- Who uses MongoDB: https://www.mongodb.com/solutions/customer-case-studies
