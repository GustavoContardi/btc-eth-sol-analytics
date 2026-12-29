# Modelo multidimensional

Constelación con dos tablas de hechos en el esquema `dw` de PostgreSQL. Comparten las dimensiones de tiempo, red y rango de saturación.

```mermaid
erDiagram
    dim_tiempo           ||--o{ hechos_transacciones : ""
    dim_red              ||--o{ hechos_transacciones : ""
    dim_rango_saturacion ||--o{ hechos_transacciones : ""
    dim_tipo_operacion   ||--o{ hechos_transacciones : ""
    dim_rango_monto      ||--o{ hechos_transacciones : ""
    dim_rango_comision   ||--o{ hechos_transacciones : ""
    dim_tiempo           ||--o{ hechos_bloques : ""
    dim_red              ||--o{ hechos_bloques : ""
    dim_rango_saturacion ||--o{ hechos_bloques : ""

    hechos_transacciones {
        smallint id_red PK, FK
        integer id_tiempo PK, FK
        bigint numero_bloque PK
        integer indice PK
        smallint id_tipo_operacion FK
        smallint id_rango_monto FK
        smallint id_rango_comision FK
        smallint id_rango_saturacion FK
        boolean exitosa
        numeric comision_usd
        numeric valor_usd
        numeric comision_nativa
        numeric tarifa_base_nativa
        numeric propina_nativa
        numeric valor_nativo
        bigint recurso_consumido
    }
    hechos_bloques {
        smallint id_red PK, FK
        bigint numero_bloque PK
        integer id_tiempo FK
        smallint id_rango_saturacion FK
        integer cantidad_transacciones
        integer cantidad_fallidas
        integer cantidad_votos
        numeric comisiones_usd
        numeric valor_usd
        numeric comisiones_nativa
        numeric valor_nativo
        bigint recurso_consumido
        bigint recurso_excluido
        bigint capacidad
    }
    dim_tiempo {
        integer id_tiempo PK
        date fecha
        smallint anio
        smallint mes
        varchar nombre_mes
        smallint dia
        smallint hora
        smallint dia_semana
        varchar nombre_dia
        boolean es_fin_semana
    }
    dim_red {
        smallint id_red PK
        varchar nombre
        varchar simbolo
        varchar modelo_datos
        varchar unidad_recurso
        text capacidad
    }
    dim_rango_saturacion {
        smallint id_rango_saturacion PK
        varchar etiqueta
        numrange rango
    }
    dim_tipo_operacion {
        smallint id_tipo_operacion PK
        varchar nombre
        text descripcion
    }
    dim_rango_monto {
        smallint id_rango_monto PK
        varchar etiqueta
        numrange rango_usd
    }
    dim_rango_comision {
        smallint id_rango_comision PK
        varchar etiqueta
        numrange rango_usd
    }
```

## Granularidad

| Tabla | Una fila es | No incluye |
|---|---|---|
| `hechos_transacciones` | una transacción dentro de un bloque | votos de Solana ni coinbase de Bitcoin |
| `hechos_bloques` | un bloque de una red | — |
| `agg_red_hora` | una red en una hora | — |

`numero_bloque` es una dimensión degenerada: identifica al bloque sin tener una tabla propia.

## Por qué los hechos no comparten todas las dimensiones

Un bloque contiene transacciones de muchos tipos, montos y comisiones, así que no tiene un único valor para esas dimensiones. Incluirlas en `hechos_bloques` obligaría a tener varias filas por bloque y a repetir su capacidad en cada una. Al sumar la capacidad, la saturación daría menos que la real.

El análisis por tipo de operación, monto o comisión se hace sobre `hechos_transacciones`.

## Cómo se agrega cada medida

| Tipo | Medidas | Regla |
|---|---|---|
| Aditivas | cantidad de transacciones, comisiones en USD, valor en USD | Se suman por cualquier dimensión |
| Aditivas dentro de cada red | recurso consumido, capacidad, montos en moneda nativa | No se suman entre redes: cada una usa su unidad |
| Cociente | saturación | `sum(recurso_consumido) / sum(capacidad)`. No se guarda ni se promedia |
| No aditivas | mediana y percentil 95 de la comisión | `PERCENTILE_CONT` sobre `hechos_transacciones`, precalculado por red y hora |

La cotización no se guarda en el modelo: solo se usa en el ETL para convertir a USD.

## De transacciones a bloques

El ETL calcula `hechos_bloques` agregando las transacciones de cada bloque:

- **Cantidades, comisiones y valor:** solo las transacciones de `hechos_transacciones`.
- **`recurso_consumido`:** todas, también votos y coinbase, porque ocupan lugar en el bloque.
- **`recurso_excluido`:** la parte de votos y coinbase. Permite controlar que `recurso_consumido - recurso_excluido` coincida con la suma de las transacciones.
- **`capacidad`:** 1.000.000 de vbytes en Bitcoin, la mitad del límite de gas en Ethereum y 48.000.000 de unidades de cómputo en Solana.

## Diseño físico

- `hechos_transacciones` está particionada por red y por día. Una consulta de un día o de una red lee solo sus particiones.
- `CALL dw.preparar_ventana(desde, hasta)` agrega horas a `dim_tiempo` y crea las particiones. La ventana base, del 15 al 21 de abril de 2024, ya queda preparada.
- `CALL dw.actualizar_agg_red_hora(desde, hasta)` recalcula los agregados de un período.
- `dw.v_red_hora` muestra los agregados con la saturación ya calculada.

## Provisorio

- Los cortes de los rangos se revisan con los datos reales.
- La regla para asignar el tipo de operación en cada red se define en el ETL.
