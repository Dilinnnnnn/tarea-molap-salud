"""Ejecuta el modelo estrella, la vista materializada y las consultas MOLAP.

El código SQL está escrito en sintaxis PostgreSQL. DuckDB no implementa
CREATE MATERIALIZED VIEW, así que este runner la sustituye por
CREATE TABLE AS SELECT (equivalente físico: los datos se persisten).

Uso:  python scripts/run_duckdb.py
Salida: resultados/resultados_consultas.md y resultados/*.csv
"""
import csv
import os
import re
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
os.chdir(ROOT)
OUT = ROOT / "resultados"
OUT.mkdir(exist_ok=True)


PG_TO_DUCKDB_DATE_FMT = {
    "YYYYMMDD": "%Y%m%d",
    "YYYY-MM": "%Y-%m",
    "Month": "%B",
}


def to_duckdb_sql(sql: str) -> str:
    sql = re.sub(r"CREATE\s+MATERIALIZED\s+VIEW", "CREATE TABLE", sql, flags=re.I)

    def replace_to_char(match):
        column, fmt = match.group(1), match.group(2)
        fmt = PG_TO_DUCKDB_DATE_FMT.get(fmt, fmt)
        return f"STRFTIME({column}, '{fmt}')"

    return re.sub(
        r"TO_CHAR\s*\(\s*(\w+)\s*,\s*'([^']+)'\s*\)",
        replace_to_char,
        sql,
        flags=re.I,
    )


def run_script(con, path: Path) -> None:
    sql = to_duckdb_sql(path.read_text(encoding="utf-8-sig"))
    if hasattr(duckdb, "extract_statements"):
        for stmt in duckdb.extract_statements(sql):
            if stmt.query.strip():
                con.execute(stmt.query)
    else:
        con.execute(sql)


def extract_queries(sql: str):
    """Devuelve [(nombre, sentencia SQL)] usando los marcadores @QUERY."""
    parts = re.split(r"^\s*--\s*@QUERY\s+(\S+)\s*$", sql, flags=re.M)
    return [(parts[i], parts[i + 1]) for i in range(1, len(parts), 2)]


def main() -> None:
    con = duckdb.connect()

    for name in (
        "01_staging.sql",
        "02_load_staging.sql",
        "03_star_schema.sql",
        "04_load_fact.sql",
        "05_materialized_view.sql",
    ):
        run_script(con, ROOT / "sql" / name)
        print(f"[ok] {name}")

    checks = {
        "visitas en staging": con.execute("SELECT COUNT(*) FROM stg_visits").fetchone()[0],
        "visitas en hechos": con.execute("SELECT COUNT(*) FROM fact_visits").fetchone()[0],
        "filas en vista materializada": con.execute("SELECT COUNT(*) FROM mv_olap_visits").fetchone()[0],
        "filas en cubo materializado": con.execute("SELECT COUNT(*) FROM mv_cubo_molap").fetchone()[0],
    }
    for k, v in checks.items():
        print(f"     {k}: {v}")

    sql_queries = (ROOT / "sql" / "06_consultas_molap.sql").read_text(encoding="utf-8-sig")
    md = [
        "# Resultados de las consultas MOLAP",
        "",
        "Generados automáticamente por `scripts/run_duckdb.py` sobre `data/salud.csv`.",
        "",
    ]
    for title, stmt in extract_queries(sql_queries):
        cur = con.execute(stmt)
        cols = [d[0] for d in cur.description]
        rows = cur.fetchall()
        md.extend([f"## {title}", "", "| " + " | ".join(cols) + " |",
                   "|" + "|".join(["---"] * len(cols)) + "|"])
        for row in rows:
            md.append("| " + " | ".join("NULL" if v is None else str(v) for v in row) + " |")
        md.append("")
        with open(OUT / f"{title}.csv", "w", newline="", encoding="utf-8") as fh:
            writer = csv.writer(fh)
            writer.writerow(cols)
            writer.writerows(rows)
        print(f"     {title}: {len(rows)} filas")

    (OUT / "resultados_consultas.md").write_text("\n".join(md), encoding="utf-8")
    print(f"[ok] resultados escritos en {OUT}")


if __name__ == "__main__":
    main()
