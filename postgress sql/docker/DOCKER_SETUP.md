# PostgreSQL 15 + PostGIS with Docker (Mac and Windows)

This folder builds a small Docker image: **PostgreSQL 15 with the PostGIS map extension**, with
the **`pustak_bhandar`** database already loaded. You need it for the map slides in Part 5
(`gis_demo_pg.sql`). The JSON slides (`json_demo_pg.sql`) work on any PostgreSQL, but they also
work here.

- It does **not** touch a PostgreSQL you installed earlier. That one uses port **5432**; this
  one uses port **5433**.
- The same files build on **Apple-chip Macs** (arm64) and on **Intel Macs and Windows PCs**
  (amd64). Both were built and tested.
- The first build needs the internet (it downloads about 700 MB). After that it starts in a
  few seconds and works offline.

| File | What it does |
|---|---|
| `Dockerfile` | Starts from the official `postgres:15-bookworm` image and installs PostGIS 3 |
| `01_postgis.sql` | Runs on the first start: `CREATE EXTENSION postgis;` |
| `compose.yaml` | The settings: port 5433, password, time zone, where the data is kept |
| `Dockerfile.dockerignore` | Sends only the six `.sql` files the image needs to Docker |

The image copies `../pustak_bhandar_pg.sql` and loads it on the first start. It also copies the
lecture files `objects_demo_pg.sql`, `json_demo_pg.sql`, `gis_demo_pg.sql` and
`pustak_bhandar_answers.sql` into the folder `/demo` inside the container. So keep the
`docker` folder inside the `postgress sql` folder, next to those files.

---

## Mac (macOS 13 or newer, Apple chip or Intel)

1. **Which chip do you have?** Apple menu → **About This Mac** → "Chip: Apple M…" means
   **Apple chip**; "Processor: Intel" means **Intel chip**.
2. **Install Docker Desktop.** Go to docker.com → Products → Docker Desktop → **Download for
   Mac** and pick your chip. Open the `.dmg` and drag Docker into Applications.
   Or, with Homebrew:
   ```bash
   brew install --cask docker
   ```
3. **Start Docker.** Open **Docker** from Applications, accept the terms (free for students and
   personal use), skip the sign-in if you like. Wait until the whale icon in the menu bar says
   **Docker Desktop is running**.
4. **Check it** in Terminal:
   ```bash
   docker --version
   ```
   ```bash
   docker compose version
   ```
   Both should print a version number.
5. **Go to this folder.** If the lecture folder is in Downloads:
   ```bash
   cd ~/Downloads/"postgress sql"/docker
   ```
   (Or type `cd ` with a space, drag the `docker` folder from Finder into Terminal, press Return.)
6. **Build and start:**
   ```bash
   docker compose up -d --build
   ```
   The first time takes 2 to 5 minutes, depending on your internet. The last lines are:
   ```
    db  Built
    Volume "pustak_pgdata"  Created
    Container pustak-postgis  Started
   ```
7. **Is it ready?**
   ```bash
   docker compose ps
   ```
   STATUS should say **(healthy)**, and PORTS `127.0.0.1:5433->5432/tcp`.

## Windows 10 (22H2) or Windows 11, 64-bit

1. **Is virtualization on?** Ctrl+Shift+Esc → Task Manager → **Performance** → **CPU**. It
   should say **Virtualization: Enabled**. If it says Disabled, restart into the BIOS/UEFI
   (usually F2, F10, F12 or Del while starting) and turn on **Intel VT-x** / **Intel
   Virtualization Technology** or **AMD-V** / **SVM Mode**.
2. **Install WSL 2** (the Linux part of Windows that Docker uses). Right-click Start →
   **Terminal (Admin)** or **Windows PowerShell (Admin)**, then:
   ```powershell
   wsl --install
   ```
   Restart the PC when it asks. If WSL is already installed, update it instead:
   ```powershell
   wsl --update
   ```
3. **Install Docker Desktop.** docker.com → Products → Docker Desktop → **Download for
   Windows**: **AMD64** for normal Intel/AMD laptops, **ARM64** only for Snapdragon laptops.
   Run the installer and keep **Use WSL 2 instead of Hyper-V** ticked. Sign out and in again
   if it asks.
4. **Start Docker Desktop** from the Start menu, accept the terms, skip the sign-in if you
   like. Wait until the bottom-left corner says **Engine running**. Docker needs about 4 GB of
   free RAM: close heavy programs if it is slow.
5. **Check it** in a normal PowerShell window:
   ```powershell
   docker --version
   ```
   ```powershell
   docker compose version
   ```
6. **Go to this folder.** If the lecture folder is in Downloads:
   ```powershell
   cd "$HOME\Downloads\postgress sql\docker"
   ```
   (Or open the `docker` folder in File Explorer, click the address bar, type `powershell`,
   press Enter.)
7. **Build and start:**
   ```powershell
   docker compose up -d --build
   ```
   The first time takes 2 to 5 minutes. Then check:
   ```powershell
   docker compose ps
   ```
   STATUS should say **(healthy)**.

---

## Connect DBeaver

Database → **New Database Connection** → **PostgreSQL** → Next:

| Field | Value |
|---|---|
| Host | `localhost` (if it will not connect, type `127.0.0.1`) |
| Port | **`5433`** |
| Database | `pustak_bhandar` |
| Username | `postgres` |
| Password | `postgres` |

Click **Test Connection** (let DBeaver download the driver if it asks), then **Finish**. Open a
SQL editor on the new connection and run:

```sql
SELECT postgis_version();
```
```
3.7 USE_GEOS=1 USE_PROJ=1 USE_STATS=1
```

Then open `json_demo_pg.sql` or `gis_demo_pg.sql` from the lecture folder in that editor and
run it with **Execute SQL Script** (Alt+X). Some statements fail on purpose (6 in the JSON file,
2 in the map file); when DBeaver asks, choose **Skip**.

**See points on a map in DBeaver:** run `SELECT name, location::geometry FROM branch;` (after
M0 in `gis_demo_pg.sql` has run), click a value in the `location` column and open the **Value**
panel (F7).

## Without DBeaver: psql inside the container

Nothing else to install:

```bash
docker exec -it pustak-postgis psql -U postgres -d pustak_bhandar
```

Inside psql, run a lecture file, then quit:

```
\i /demo/gis_demo_pg.sql
\q
```

Or run a file in one line:

```bash
docker exec pustak-postgis psql -U postgres -d pustak_bhandar -f /demo/json_demo_pg.sql
```

## Everyday commands (run them in the `docker` folder)

| Command | What it does |
|---|---|
| `docker compose stop` | Stop the database. Your data is kept |
| `docker compose start` | Start it again (a few seconds) |
| `docker compose ps` | Is it running? Is it healthy? |
| `docker compose logs db` | What PostgreSQL printed (look for "ready to accept connections") |
| `docker compose down -v` then `docker compose up -d` | Throw your changes away and load a **fresh** Pustak Bhandar |
| `docker compose down -v --rmi local` | Remove everything this folder created: the container, its data and the `pustak-postgis:15` image |

The data lives in a Docker volume called `pustak_pgdata`, so it survives `stop`, `start` and
restarting the laptop. Only `down -v` deletes it. To also delete the downloaded base image:
`docker image rm postgres:15-bookworm`.

If you change `pustak_bhandar_pg.sql` or another `.sql` file, rebuild and reload:
`docker compose down -v` then `docker compose up -d --build`.

## If something goes wrong

| You see | Do this |
|---|---|
| `port is already allocated` or `address already in use` (port 5433) | Something else uses 5433. In `compose.yaml` change `"127.0.0.1:5433:5432"` to `"127.0.0.1:5434:5432"`, run `docker compose up -d` again and use port 5434 in DBeaver |
| `Cannot connect to the Docker daemon` (Mac) or `error during connect` … `The system cannot find the file specified` (Windows) | Docker Desktop is not running. Start it and wait for "running" |
| Docker Desktop says WSL is too old or not installed (Windows) | PowerShell as Administrator: `wsl --update`, then restart Docker Desktop |
| `Virtualization support not detected` (Windows) | Turn on virtualization in the BIOS (step 1) |
| `password authentication failed for user "postgres"` in DBeaver | You are on port **5432**, your own PostgreSQL. Use **5433** |
| `Connection refused` in DBeaver | The container is not running (`docker compose ps`), or use `127.0.0.1` as the host |
| `database "pustak_bhandar" does not exist` | The first start was interrupted. Run `docker compose down -v`, then `docker compose up -d` |
| `error getting credentials … docker-credential-desktop: executable file not found` (Mac) | Quit Docker Desktop, open it again, then open a **new** Terminal window. If it stays, run `export PATH="$PATH:/Applications/Docker.app/Contents/Resources/bin"` in that Terminal and try again |
| `no configuration file provided: not found` | You are in the wrong folder. `cd` into the `docker` folder first |
| `function st_makepoint(...) does not exist` | You are connected to your own PostgreSQL (port 5432), which has no PostGIS. Use port 5433 |

## Without Docker

You can also add PostGIS to a PostgreSQL you installed yourself:
- **Windows** (EDB installer): open **Stack Builder** from the Start menu → your PostgreSQL →
  **Spatial Extensions** → PostGIS. Then `CREATE EXTENSION postgis;` in `pustak_bhandar`.
- **Mac**: **Postgres.app** includes PostGIS: `CREATE EXTENSION postgis;`.
- **Ubuntu**: `sudo apt install postgresql-15-postgis-3` (use your PostgreSQL version).

The password `postgres` is only acceptable because this container listens on your own laptop
(`127.0.0.1`) and holds made-up practice data. Never use it on a real server.
