-- Tablas de hechos de la constelación.

-- Granularidad: un bloque de una red.
CREATE TABLE dw.hechos_bloques (
    id_red                  smallint       NOT NULL REFERENCES dw.dim_red,
    numero_bloque           bigint         NOT NULL,
    id_tiempo               integer        NOT NULL REFERENCES dw.dim_tiempo,
    id_rango_saturacion     smallint       NOT NULL REFERENCES dw.dim_rango_saturacion,
    -- Aditivas
    cantidad_transacciones  integer        NOT NULL CHECK (cantidad_transacciones >= 0),
    cantidad_fallidas       integer        NOT NULL CHECK (cantidad_fallidas >= 0),
    cantidad_votos          integer        NOT NULL CHECK (cantidad_votos >= 0),
    comisiones_usd          numeric(24,10) NOT NULL CHECK (comisiones_usd >= 0),
    valor_usd               numeric(24,10) NOT NULL CHECK (valor_usd >= 0),
    -- Aditivas solo dentro de cada red
    comisiones_nativa       numeric(38,18) NOT NULL CHECK (comisiones_nativa >= 0),
    valor_nativo            numeric(38,18) NOT NULL CHECK (valor_nativo >= 0),
    recurso_consumido       bigint         NOT NULL CHECK (recurso_consumido >= 0),
    recurso_excluido        bigint         NOT NULL CHECK (recurso_excluido >= 0),
    capacidad               bigint         NOT NULL CHECK (capacidad > 0),
    PRIMARY KEY (id_red, numero_bloque),
    CHECK (cantidad_fallidas <= cantidad_transacciones),
    CHECK (recurso_excluido <= recurso_consumido)
);
CREATE INDEX ON dw.hechos_bloques (id_tiempo);

COMMENT ON TABLE dw.hechos_bloques IS
    'Una fila por bloque. La saturación no se guarda: es sum(recurso_consumido) / sum(capacidad)';
COMMENT ON COLUMN dw.hechos_bloques.numero_bloque IS 'Dimensión degenerada. En Solana es el slot';
COMMENT ON COLUMN dw.hechos_bloques.cantidad_transacciones IS 'Sin votos de Solana ni coinbase de Bitcoin';
COMMENT ON COLUMN dw.hechos_bloques.comisiones_usd IS 'Sin las comisiones de los votos de Solana';
COMMENT ON COLUMN dw.hechos_bloques.recurso_consumido IS
    'Todo lo que ocupa el bloque, con votos y coinbase. En vbytes, gas o unidades de cómputo';
COMMENT ON COLUMN dw.hechos_bloques.recurso_excluido IS
    'Parte de recurso_consumido que corresponde a votos y coinbase, que no están en hechos_transacciones';
COMMENT ON COLUMN dw.hechos_bloques.capacidad IS 'En la misma unidad que recurso_consumido. Ver dim_red.capacidad';

-- Granularidad: una transacción incluida en un bloque, sin votos de Solana ni coinbase de Bitcoin.
CREATE TABLE dw.hechos_transacciones (
    id_red              smallint       NOT NULL REFERENCES dw.dim_red,
    id_tiempo           integer        NOT NULL REFERENCES dw.dim_tiempo,
    numero_bloque       bigint         NOT NULL,
    indice              integer        NOT NULL CHECK (indice >= 0),
    id_tipo_operacion   smallint       NOT NULL REFERENCES dw.dim_tipo_operacion,
    id_rango_monto      smallint       NOT NULL REFERENCES dw.dim_rango_monto,
    id_rango_comision   smallint       NOT NULL REFERENCES dw.dim_rango_comision,
    id_rango_saturacion smallint       NOT NULL REFERENCES dw.dim_rango_saturacion,
    exitosa             boolean        NOT NULL,
    -- Aditivas
    comision_usd        numeric(24,10) NOT NULL CHECK (comision_usd >= 0),
    valor_usd           numeric(24,10) NOT NULL CHECK (valor_usd >= 0),
    -- Aditivas solo dentro de cada red
    comision_nativa     numeric(38,18) NOT NULL CHECK (comision_nativa >= 0),
    tarifa_base_nativa  numeric(38,18) CHECK (tarifa_base_nativa >= 0),
    propina_nativa      numeric(38,18) CHECK (propina_nativa >= 0),
    valor_nativo        numeric(38,18) NOT NULL CHECK (valor_nativo >= 0),
    recurso_consumido   bigint         NOT NULL CHECK (recurso_consumido >= 0),
    -- La clave incluye id_tiempo porque PostgreSQL exige las columnas de partición
    PRIMARY KEY (id_red, id_tiempo, numero_bloque, indice),
    CHECK ((tarifa_base_nativa IS NULL) = (propina_nativa IS NULL)),
    CHECK (tarifa_base_nativa + propina_nativa = comision_nativa)
) PARTITION BY LIST (id_red);

-- Una partición por red y, dentro de cada una, una por día (las crea dw.preparar_ventana).
CREATE TABLE dw.hechos_transacciones_btc PARTITION OF dw.hechos_transacciones
    FOR VALUES IN (1) PARTITION BY RANGE (id_tiempo);
CREATE TABLE dw.hechos_transacciones_eth PARTITION OF dw.hechos_transacciones
    FOR VALUES IN (2) PARTITION BY RANGE (id_tiempo);
CREATE TABLE dw.hechos_transacciones_sol PARTITION OF dw.hechos_transacciones
    FOR VALUES IN (3) PARTITION BY RANGE (id_tiempo);

COMMENT ON TABLE dw.hechos_transacciones IS
    'Una fila por transacción. La mediana y el percentil 95 de la comisión se calculan sobre esta tabla';
COMMENT ON COLUMN dw.hechos_transacciones.numero_bloque IS 'Dimensión degenerada. En Solana es el slot';
COMMENT ON COLUMN dw.hechos_transacciones.indice IS 'Posición dentro del bloque. En Bitcoin la genera el ETL';
COMMENT ON COLUMN dw.hechos_transacciones.id_rango_saturacion IS 'Saturación del bloque que incluye la transacción';
COMMENT ON COLUMN dw.hechos_transacciones.exitosa IS 'Las fallidas se incluyen porque también pagan comisión';
COMMENT ON COLUMN dw.hechos_transacciones.tarifa_base_nativa IS 'Solo en Ethereum; NULL en las otras redes';
COMMENT ON COLUMN dw.hechos_transacciones.propina_nativa IS 'Solo en Ethereum; NULL en las otras redes';
COMMENT ON COLUMN dw.hechos_transacciones.valor_nativo IS 'Solo moneda nativa (BTC, ETH, SOL), sin tokens';
