-- Dimensiones. Tiempo, red y rango de saturación son compartidas por las dos tablas de hechos.

CREATE TABLE dw.dim_tiempo (
    id_tiempo     integer     PRIMARY KEY,
    fecha         date        NOT NULL,
    anio          smallint    NOT NULL,
    mes           smallint    NOT NULL CHECK (mes BETWEEN 1 AND 12),
    nombre_mes    varchar(10) NOT NULL,
    dia           smallint    NOT NULL CHECK (dia BETWEEN 1 AND 31),
    hora          smallint    NOT NULL CHECK (hora BETWEEN 0 AND 23),
    dia_semana    smallint    NOT NULL CHECK (dia_semana BETWEEN 1 AND 7),
    nombre_dia    varchar(10) NOT NULL,
    es_fin_semana boolean     NOT NULL,
    UNIQUE (fecha, hora),
    CHECK (id_tiempo = anio * 1000000 + mes * 10000 + dia * 100 + hora),
    CHECK (fecha = make_date(anio, mes, dia))
);
COMMENT ON TABLE dw.dim_tiempo IS 'Una fila por hora, en UTC. Jerarquía: año, mes, día, hora';
COMMENT ON COLUMN dw.dim_tiempo.id_tiempo IS 'Clave con formato AAAAMMDDHH. Permite particionar los hechos por día';
COMMENT ON COLUMN dw.dim_tiempo.dia_semana IS '1 = lunes, 7 = domingo';

CREATE TABLE dw.dim_red (
    id_red         smallint    PRIMARY KEY,
    nombre         varchar(20) NOT NULL UNIQUE,
    simbolo        varchar(5)  NOT NULL UNIQUE,
    modelo_datos   varchar(10) NOT NULL CHECK (modelo_datos IN ('UTXO', 'Cuentas')),
    unidad_recurso varchar(30) NOT NULL,
    capacidad      text        NOT NULL
);
COMMENT ON TABLE dw.dim_red IS 'Una fila por red';
COMMENT ON COLUMN dw.dim_red.unidad_recurso IS 'Unidad en la que la red mide el recurso consumido';
COMMENT ON COLUMN dw.dim_red.capacidad IS 'Cómo se define la capacidad del bloque al calcular la saturación';

CREATE TABLE dw.dim_tipo_operacion (
    id_tipo_operacion smallint    PRIMARY KEY,
    nombre            varchar(40) NOT NULL UNIQUE,
    descripcion       text        NOT NULL
);

-- Rangos: numrange permite que la base garantice que no se superponen.
CREATE TABLE dw.dim_rango_monto (
    id_rango_monto smallint    PRIMARY KEY,
    etiqueta       varchar(40) NOT NULL UNIQUE,
    rango_usd      numrange    NOT NULL CHECK (NOT isempty(rango_usd)),
    EXCLUDE USING gist (rango_usd WITH &&)
);
COMMENT ON TABLE dw.dim_rango_monto IS 'Rangos del valor transferido, en USD';

CREATE TABLE dw.dim_rango_comision (
    id_rango_comision smallint    PRIMARY KEY,
    etiqueta          varchar(40) NOT NULL UNIQUE,
    rango_usd         numrange    NOT NULL CHECK (NOT isempty(rango_usd)),
    EXCLUDE USING gist (rango_usd WITH &&)
);
COMMENT ON TABLE dw.dim_rango_comision IS 'Rangos de la comisión pagada, en USD';

CREATE TABLE dw.dim_rango_saturacion (
    id_rango_saturacion smallint    PRIMARY KEY,
    etiqueta            varchar(40) NOT NULL UNIQUE,
    rango               numrange    NOT NULL CHECK (NOT isempty(rango)),
    EXCLUDE USING gist (rango WITH &&)
);
COMMENT ON TABLE dw.dim_rango_saturacion IS
    'Rangos de saturación del bloque (1 = 100 %). Ethereum supera el 100 % porque se mide contra el objetivo de gas';
