-- Crea el data warehouse completo en el esquema "dw", en una única transacción.
-- Si el esquema ya existe, falla sin modificar nada.
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

CREATE SCHEMA dw;
COMMENT ON SCHEMA dw IS 'Data warehouse de saturación y comisiones en Bitcoin, Ethereum y Solana';

\ir ddl/01_dimensiones.sql
\ir ddl/02_hechos.sql
\ir ddl/03_ventana.sql
\ir ddl/04_catalogos.sql
\ir agregados/agg_red_hora.sql

-- Ventana base de la propuesta. Para extenderla: CALL dw.preparar_ventana(desde, hasta);
CALL dw.preparar_ventana(DATE '2024-04-15', DATE '2024-04-21');

COMMIT;
