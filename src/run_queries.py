"""Run every .sql file in sql/ and export each result as a CSV.

Input:  sql/*.sql and data/processed/runs.db
Output: data/exports/<query_name>.csv   (all results, private, git-ignored)
        data/public/<query_name>.csv    (ONLY allowlisted queries, safe to
                                         upload to Tableau Public)
"""
import sqlite3
from pathlib import Path

import pandas as pd

DB_PATH = Path("data/processed/runs.db")
SQL_DIR = Path("sql")
OUT_DIR = Path("data/exports")
PUBLIC_DIR = Path("data/public")

# Only these queries may be published. Add a name here on purpose, never by accident.
PUBLIC_QUERIES = {
    "01_weekly_consistency",
    "03_first_vs_last_10",
    "04_pace_by_distance_band",
    "05_pace_by_effort",
    "06_public_runs",
}

# Guardrail: public files must never contain exact run dates.
BANNED_PUBLIC_COLUMNS = {
    "run_date",
    "run_datetime_utc",
    "first_run_date",
    "last_run_date",
}


def main() -> None:
    sql_files = sorted(SQL_DIR.glob("*.sql"))
    if not sql_files:
        raise SystemExit(f"No .sql files found in {SQL_DIR.resolve()}")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PUBLIC_DIR.mkdir(parents=True, exist_ok=True)
    for old_file in PUBLIC_DIR.glob("*.csv"):  # start clean so stale files can't linger
        old_file.unlink()

    conn = sqlite3.connect(DB_PATH)
    try:
        for sql_file in sql_files:
            query = sql_file.read_text()
            if not query.strip():
                raise SystemExit(
                    f"{sql_file.name} is empty. Paste the query into it and save."
                )
            result = pd.read_sql_query(query, conn)
            result.to_csv(OUT_DIR / f"{sql_file.stem}.csv", index=False)
            line = f"{sql_file.name}: {len(result)} rows"

            if sql_file.stem in PUBLIC_QUERIES:
                leaked = BANNED_PUBLIC_COLUMNS & set(result.columns)
                if leaked:
                    raise SystemExit(
                        f"{sql_file.name} is on the public list but has exact-date "
                        f"columns {sorted(leaked)}. Fix the query before publishing."
                    )
                result.to_csv(PUBLIC_DIR / f"{sql_file.stem}.csv", index=False)
                line += "  [PUBLIC]"
            print(line)
    finally:
        conn.close()


if __name__ == "__main__":
    main()