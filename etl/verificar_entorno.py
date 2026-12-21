"""Comprueba que el contenedor de ETL puede usar DuckDB, Parquet y PostgreSQL.

No consulta BigQuery ni deja datos en el data warehouse.
"""

import os
import tempfile
from pathlib import Path

import duckdb
import psycopg

DATOS = Path("/app/data")


def verificar_duckdb() -> None:
    """Escribe y relee un Parquet en cada capa de data/."""
    with duckdb.connect() as con:
        con.execute(f"SET memory_limit = '{os.environ['DUCKDB_MEMORY_LIMIT']}'")
        for capa in ("raw", "staging"):
            with tempfile.TemporaryDirectory(dir=DATOS / capa, prefix=".prueba-") as tmp:
                archivo = f"{tmp}/prueba.parquet"
                con.execute(f"COPY (SELECT range AS n FROM range(1000)) TO '{archivo}' (FORMAT parquet)")
                filas, suma = con.execute(f"SELECT count(*), sum(n) FROM '{archivo}'").fetchone()
                if (filas, suma) != (1000, 499500):
                    raise RuntimeError(f"Lectura incorrecta en {capa}: {filas} filas, suma {suma}")
    print(f"DuckDB {duckdb.__version__}: lee y escribe Parquet en data/raw y data/staging")


def verificar_postgres() -> None:
    """Se conecta con las variables PG* y prueba PERCENTILE_CONT."""
    with psycopg.connect() as con:
        version, zona = con.execute(
            "SELECT current_setting('server_version'), current_setting('TimeZone')"
        ).fetchone()
        mediana = con.execute(
            "SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY n) FROM generate_series(1, 4) AS n"
        ).fetchone()[0]
    if mediana != 2.5:
        raise RuntimeError(f"Mediana incorrecta: {mediana}")
    if zona != "UTC":
        raise RuntimeError(f"PostgreSQL debería usar UTC y usa {zona}")
    print(f"PostgreSQL {version}: conexión, zona horaria UTC y PERCENTILE_CONT correctos")


if __name__ == "__main__":
    verificar_duckdb()
    verificar_postgres()
    print("Entorno listo")
