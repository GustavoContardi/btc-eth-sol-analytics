-- Agregados por red y hora.

CREATE TABLE dw.agg_red_hora (
    id_red                 smallint       NOT NULL REFERENCES dw.dim_red,
    id_tiempo              integer        NOT NULL REFERENCES dw.dim_tiempo,
    -- Aditivas
    cantidad_bloques       integer        NOT NULL,
    cantidad_transacciones bigint         NOT NULL,
    comisiones_usd         numeric(24,10) NOT NULL,
    valor_usd              numeric(24,10) NOT NULL,
    -- Aditivas solo dentro de cada red
    recurso_consumido      numeric        NOT NULL,
    capacidad              numeric        NOT NULL,
    -- No aditivas: solo valen para esta red y esta hora
    comision_mediana_usd   numeric(24,10),
    comision_p95_usd       numeric(24,10),
    PRIMARY KEY (id_red, id_tiempo)
);
COMMENT ON TABLE dw.agg_red_hora IS 'Agregados por red y hora. Se carga con dw.actualizar_agg_red_hora';
COMMENT ON COLUMN dw.agg_red_hora.comision_mediana_usd IS 'No aditiva: no sumar ni promediar. NULL si no hubo transacciones';
COMMENT ON COLUMN dw.agg_red_hora.comision_p95_usd IS 'No aditiva: no sumar ni promediar. NULL si no hubo transacciones';

-- Recalcula el período: las sumas salen de los bloques y los percentiles, de las transacciones.
CREATE PROCEDURE dw.actualizar_agg_red_hora(desde date, hasta date)
LANGUAGE plpgsql AS $$
DECLARE
    id_desde integer := to_char(desde, 'YYYYMMDD') || '00';
    id_hasta integer := to_char(hasta, 'YYYYMMDD') || '23';
BEGIN
    IF desde IS NULL OR hasta IS NULL OR desde > hasta THEN
        RAISE EXCEPTION 'Período inválido: % a %', desde, hasta;
    END IF;

    DELETE FROM dw.agg_red_hora WHERE id_tiempo BETWEEN id_desde AND id_hasta;

    INSERT INTO dw.agg_red_hora
    SELECT b.*, p.mediana, p.p95
    FROM (
        SELECT id_red, id_tiempo, count(*), sum(cantidad_transacciones),
               sum(comisiones_usd), sum(valor_usd), sum(recurso_consumido), sum(capacidad)
        FROM dw.hechos_bloques
        WHERE id_tiempo BETWEEN id_desde AND id_hasta
        GROUP BY id_red, id_tiempo
    ) AS b
    LEFT JOIN (
        SELECT id_red, id_tiempo,
               percentile_cont(0.5)  WITHIN GROUP (ORDER BY comision_usd) AS mediana,
               percentile_cont(0.95) WITHIN GROUP (ORDER BY comision_usd) AS p95
        FROM dw.hechos_transacciones
        WHERE id_tiempo BETWEEN id_desde AND id_hasta
        GROUP BY id_red, id_tiempo
    ) AS p USING (id_red, id_tiempo);
END;
$$;

-- La saturación es un cociente: se calcula al consultar. Para agrupar horas,
-- dividir sum(recurso_consumido) por sum(capacidad), nunca promediar esta columna.
CREATE VIEW dw.v_red_hora AS
SELECT r.nombre AS red, t.fecha, t.hora,
       a.cantidad_bloques, a.cantidad_transacciones, a.comisiones_usd, a.valor_usd,
       a.recurso_consumido, a.capacidad,
       round(a.recurso_consumido / a.capacidad, 4) AS saturacion,
       a.comision_mediana_usd, a.comision_p95_usd
FROM dw.agg_red_hora AS a
JOIN dw.dim_red    AS r USING (id_red)
JOIN dw.dim_tiempo AS t USING (id_tiempo);
