"""
Migrates data from nvh_analysis.db (SQLite) into your local MySQL database.

BEFORE RUNNING:
  1. Install MySQL Community Server (done - you've confirmed this)
  2. Run 01_schema.sql against your MySQL instance first:
       mysql -u root -p < 01_schema.sql
     (this creates the nvh_analysis database and all 8 tables)
  3. pip install pymysql
  4. Put nvh_analysis.db (downloaded earlier from the chat) in the SAME FOLDER
     as this script, or update SQLITE_PATH below to point to it.
  5. Set the NVH_MYSQL_PASSWORD environment variable to your MySQL root
     password (or a dedicated user's password). See .env.example.

RUN:
  python3 migrate_to_mysql.py
"""
import sqlite3
import pymysql
import os

# ---- EDIT THIS BEFORE RUNNING ----
SQLITE_PATH = "nvh_analysis.db"   # path to the .db file you downloaded

MYSQL_CONFIG = dict(
    host="localhost",
    user="root",                   # or your own MySQL username
    password=os.environ.get("NVH_MYSQL_PASSWORD", ""),
    database="nvh_analysis",
    charset="utf8mb4",
)
# ------------------------------------------------

TABLES = [
    "stg_vca_raw", "stg_nhtsa_raw", "stg_ebike_trip_index_raw",
    "DimVehicleModel", "DimWeatherCondition", "DimDate",
    "FactComplaint", "FactTripTelemetry",
]


def migrate_table(sqlite_conn, mysql_conn, table):
    cur = sqlite_conn.execute(f"SELECT * FROM {table}")
    cols = [d[0] for d in cur.description]
    rows = cur.fetchall()
    if not rows:
        print(f"  {table}: 0 rows (skipped)")
        return 0

    placeholders = ", ".join(["%s"] * len(cols))
    col_list = ", ".join(f"`{c}`" for c in cols)
    sql = f"INSERT INTO {table} ({col_list}) VALUES ({placeholders})"

    with mysql_conn.cursor() as mcur:
        batch_size = 2000
        for i in range(0, len(rows), batch_size):
            batch = rows[i:i + batch_size]
            mcur.executemany(sql, batch)
        mysql_conn.commit()

    print(f"  {table}: {len(rows):,} rows migrated")
    return len(rows)


def main():
    if not os.path.exists(SQLITE_PATH):
        print(f"ERROR: {SQLITE_PATH} not found. Make sure nvh_analysis.db is in this folder,")
        print("or update SQLITE_PATH at the top of this script.")
        return

    if not MYSQL_CONFIG["password"]:
        print("ERROR: NVH_MYSQL_PASSWORD environment variable is not set.")
        print("See .env.example for the expected variable name.")
        return

    sqlite_conn = sqlite3.connect(SQLITE_PATH)
    try:
        mysql_conn = pymysql.connect(**MYSQL_CONFIG)
    except pymysql.err.OperationalError as e:
        print(f"ERROR connecting to MySQL: {e}")
        print("Check MYSQL_CONFIG at the top of this script (password, username, host).")
        return

    print("Migrating SQLite -> MySQL...")

    with mysql_conn.cursor() as c:
        c.execute("SET FOREIGN_KEY_CHECKS=0")

    total = 0
    for table in TABLES:
        total += migrate_table(sqlite_conn, mysql_conn, table)

    with mysql_conn.cursor() as c:
        c.execute("SET FOREIGN_KEY_CHECKS=1")
    mysql_conn.commit()

    print(f"\nDone. {total:,} total rows migrated across {len(TABLES)} tables.")
    print("You can now connect Power BI directly to this MySQL database.")

    sqlite_conn.close()
    mysql_conn.close()


if __name__ == "__main__":
    main()
