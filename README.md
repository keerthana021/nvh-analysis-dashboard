# NVH Analysis Dashboard

Noise, Vibration & Harshness (NVH) analysis pipeline built during a Bosch
eBike Systems internship project. Combines NHTSA complaint data, UK VCA
vehicle certification data, and e-bike trip telemetry into a star-schema
database, visualized in Power BI.

## Quick start — just view the dashboard

`NVH_ANALYSIS_BOSCH_ASSISMENT.pbix` in this repo has the data baked in
(Power BI Import mode embeds a snapshot at save time). Download it and
open it in Power BI Desktop — no MySQL, no Python, no setup required.

The rest of this README covers rebuilding the full pipeline from scratch
(regenerating the database from source data, editing the model, refreshing
the dashboard with new data). **That part is not a one-click download** —
`nvh_analysis.db` (the SQLite source file) is intentionally excluded from
this repo for size reasons, and this repo doesn't include the scripts that
build it from the raw NHTSA/VCA/e-bike sources in the first place (that
happened outside this repo). If you need the full pipeline reproducible
from a clean checkout, the SQLite file needs to be added back or the
raw-to-SQLite step needs to be written and included — happy to do either,
just say which.

## Architecture

```
Python ETL  -->  MySQL (star schema)  -->  Power BI
```

- **Python ETL** (`migrate_to_mysql.py`) loads staged source data into MySQL
- **MySQL** (`01_schema.sql`) holds 3 staging tables (raw source data) and
  5 star-schema tables: `DimDate`, `DimVehicleModel`, `DimWeatherCondition`,
  `FactComplaint`, `FactTripTelemetry`
- **Power BI** connects to MySQL (via the native connector or ODBC — see
  below) in Import mode for the dashboard

## Setup

### 1. MySQL server

Install MySQL Community Server if you haven't already. On Windows, the
installer's configuration wizard sets up the data directory, Windows
service, and root password — if you skipped it, initialize manually from
an elevated PowerShell:

```powershell
cd 'C:\Program Files\MySQL\MySQL Server <version>\bin'
.\mysqld.exe --initialize-insecure --console
.\mysqld.exe --install MySQL
net start MySQL
.\mysql.exe -u root -e "ALTER USER 'root'@'localhost' IDENTIFIED BY 'YourPassword';"
```

### 2. Schema

```powershell
Get-Content "01_schema.sql" -Raw | & "C:\Program Files\MySQL\MySQL Server <version>\bin\mysql.exe" -u root -p
```
(Mac/Linux: `mysql -u root -p < 01_schema.sql`)

### 3. Environment variable

The ETL script reads your MySQL password from `NVH_MYSQL_PASSWORD` — it is
never hardcoded. Copy `.env.example` to `.env` and fill in your password,
or set it directly in your shell:

```powershell
$env:NVH_MYSQL_PASSWORD = "YourPassword"
```
```bash
export NVH_MYSQL_PASSWORD="YourPassword"
```

### 4. Python dependencies

```
pip install -r requirements.txt
```
On Windows, if `python`/`pip` open the Microsoft Store instead of running,
those are app-execution-alias stubs — use the `py` launcher instead
(`py -m pip install -r requirements.txt`).

### 5. Source data

Place `nvh_analysis.db` (SQLite) in this folder — see **Data sources**
below for how to regenerate it if you don't have a copy. It's not tracked
in this repo (large binary).

### 6. Run the ETL

```
py migrate_to_mysql.py
```
(Mac/Linux: `python3 migrate_to_mysql.py`)

Run this from inside the project folder — `SQLITE_PATH` is relative.

### 7. Connect Power BI

Get Data → Database → MySQL database → server `localhost`, database
`nvh_analysis`, Import mode → check the 5 star-schema tables only (skip
the `stg_*` staging tables) → Load.

If Power BI reports the connector needs additional components: its native
MySQL connector requires the .NET Framework build of **Connector/NET
8.2.0+** specifically (not the current 9.x line, which dropped it). A more
reliable alternative on Windows is connecting via **ODBC** instead — install
MySQL Connector/ODBC, create a DSN, then Get Data → Other → ODBC in Power BI.

## Data sources

Raw source data isn't included in this repo (size and licensing). Re-fetch
from:

- **NHTSA complaints** — [api.nhtsa.gov](https://api.nhtsa.gov)
- **UK VCA vehicle certification data** — [carfueldata.vehicle-certification-agency.gov.uk](https://carfueldata.vehicle-certification-agency.gov.uk)
- **E-bike trip dataset** — [github.com/SFIEssential/DualEMobilityData-datasets](https://github.com/SFIEssential/DualEMobilityData-datasets)

## Troubleshooting

- **"No database selected" running the schema** — make sure you're using
  the version of `01_schema.sql` in this repo; it includes
  `CREATE DATABASE`/`USE` statements.
- **ETL fails with "nvh_analysis.db not found"** — run it from inside this
  folder; `SQLITE_PATH` is relative.
- **ETL fails with "NVH_MYSQL_PASSWORD environment variable is not set"**
  — see Setup step 3.
- **Power BI native connector never detects any driver** — see the ODBC
  fallback in Setup step 7.
