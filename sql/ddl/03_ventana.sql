-- Prepara el DW para recibir un período: completa dim_tiempo y crea las particiones diarias.
-- Se puede repetir o extender sin afectar lo existente.
CREATE PROCEDURE dw.preparar_ventana(desde date, hasta date)
LANGUAGE plpgsql AS $$
DECLARE
    d   date;
    red text;
BEGIN
    IF desde IS NULL OR hasta IS NULL OR desde > hasta THEN
        RAISE EXCEPTION 'Ventana inválida: % a %', desde, hasta;
    END IF;

    INSERT INTO dw.dim_tiempo
    SELECT to_char(t, 'YYYYMMDDHH24')::integer,
           t::date,
           extract(year FROM t),
           extract(month FROM t),
           (ARRAY['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto',
                  'septiembre', 'octubre', 'noviembre', 'diciembre'])[extract(month FROM t)::integer],
           extract(day FROM t),
           extract(hour FROM t),
           extract(isodow FROM t),
           (ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'])[extract(isodow FROM t)::integer],
           extract(isodow FROM t) >= 6
    FROM generate_series(desde::timestamp, hasta::timestamp + interval '23 hours', interval '1 hour') AS t
    ON CONFLICT (id_tiempo) DO NOTHING;

    FOR d IN SELECT generate_series(desde::timestamp, hasta::timestamp, interval '1 day')::date LOOP
        FOREACH red IN ARRAY ARRAY['btc', 'eth', 'sol'] LOOP
            EXECUTE format(
                'CREATE TABLE IF NOT EXISTS dw.%I PARTITION OF dw.%I FOR VALUES FROM (%s) TO (%s)',
                'hechos_transacciones_' || red || '_' || to_char(d, 'YYYYMMDD'),
                'hechos_transacciones_' || red,
                to_char(d, 'YYYYMMDD') || '00',
                to_char(d + 1, 'YYYYMMDD') || '00'
            );
        END LOOP;
    END LOOP;
END;
$$;
