# btc-eth-sol-analytics

Trabajo Final Integrador de Bases de Datos Masivas (UNLu): data warehouse para comparar la saturación de bloques y las comisiones en Bitcoin, Ethereum y Solana.

- [Propuesta](<docs/Propuesta N1 - Trabajo Final Integrador.md>)
- [Decisiones y desvíos de la propuesta](docs/decisiones.md)

## Arquitectura

```
BigQuery ─┐
          ├─> data/raw (Parquet) ─> DuckDB ─> data/staging (Parquet) ─> PostgreSQL
Binance  ─┘
```

| Carpeta | Contenido |
|---|---|
| `sql/extraccion/` | Consultas de BigQuery por red |
| `sql/ddl/` | Dimensiones y tablas de hechos |
| `sql/agregados/` | Tablas de agregados |
| `etl/` | Extracción, transformación y carga |
| `validacion/` | Controles contra las fuentes |
| `data/` | Parquet `raw` y `staging` (no se suben al repositorio) |

## Puesta en marcha

1. Copiar `.env.example` a `.env` y completar `POSTGRES_PASSWORD`.
2. Levantar PostgreSQL:

   ```bash
   docker compose up -d --wait postgres
   ```

3. Comprobar el entorno:

   ```bash
   docker compose run --rm --build etl etl/verificar_entorno.py
   ```

Para detener los contenedores se usa `docker compose down`. Con la opción `-v` también **se borra el data warehouse**.

## Servicios

| Servicio | Uso | Acceso a BigQuery |
|---|---|---|
| `postgres` | Data warehouse, en `127.0.0.1:5432` | no |
| `etl` | Transformación, carga y validación, a demanda | no |
| `extraccion` | Descarga de BigQuery, a demanda | sí |

`extraccion` necesita `GCP_PROJECT` en `.env` y las credenciales que genera `gcloud auth application-default login`.
