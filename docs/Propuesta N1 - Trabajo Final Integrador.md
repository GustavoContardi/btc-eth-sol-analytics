# Propuesta N1 de Trabajo Final Integrador

Asignatura: Bases de Datos Masivas (Gestión y Análisis) – 11088. Licenciatura en Sistemas de Información, Universidad Nacional de Luján.

## 1. Título

Modelo multidimensional para comparar saturación de bloques y comisiones en Bitcoin, Ethereum y Solana.

## 2. Problema

Bitcoin, Ethereum y Solana guardan sus transacciones con modelos de datos distintos, por lo que sus registros no se pueden comparar de forma directa. Bitcoin usa salidas no gastadas (UTXO) y cobra según el tamaño de la transacción. Ethereum usa cuentas y cobra por gas consumido, con una tarifa base que se ajusta bloque a bloque.

Solana también usa cuentas, pero cobra una tarifa base fija más una propina opcional, y gran parte de sus transacciones son votos de los validadores. Si se cuentan transacciones o se suman comisiones sin tratar estas diferencias, la comparación queda sesgada.

La pregunta que guía el trabajo es: cuando la demanda sube y los bloques se llenan, ¿cuánto aumenta lo que paga un usuario en cada red?

## 3. Objetivos

Objetivo general: diseñar e implementar un data warehouse en esquema de constelación que integre transacciones y bloques de las tres redes para un mismo período, y usarlo para medir cómo responde la comisión a la saturación de los bloques.

Objetivos específicos:

1. Construir un proceso ETL que extraiga las tres redes, descarte los votos de Solana y convierta montos y comisiones a dólares.
2. Definir una medida de saturación de bloque comparable entre redes.
3. Diseñar el modelo multidimensional, con una tabla de hechos de transacciones y otra de bloques.
4. Implementar una solución ROLAP sobre PostgreSQL, con el cubo definido en Pentaho (Mondrian), y un tablero de comando con los indicadores.
5. Comparar entre redes la relación entre saturación y comisión.

## 4. Antecedentes

Bartoletti et al. (2017) proponen un framework para construir vistas analíticas sobre Bitcoin y Ethereum e integrarlas con datos externos. De ahí tomo la idea de una capa común entre los registros nativos de cada red y el análisis. Pierro y Rocha (2019) estudian los factores que influyen en las comisiones de Ethereum.

Meiklejohn et al. (2013) describen heurísticas para reconocer las salidas de vuelto en Bitcoin, que uso para estimar el valor transferido. Para el almacenamiento sigo el enfoque lakehouse descripto por Schneider et al. (2024) y el modelo columnar de Dremel (Melnik et al., 2010), en el que se basa Apache Parquet.

## 5. Datos y alcance

El presupuesto de extracción es de 1 TiB, el procesamiento gratuito mensual de BigQuery, y dentro de ese límite busco la ventana de tiempo más larga posible. Bitcoin y Ethereum ocupan una parte chica de ese volumen; el que define la ventana es Solana. Parto de la semana del 15 al 21 de abril de 2024, que incluye el halving de Bitcoin del 20 de abril, y la extiendo hasta completar el presupuesto. Según las columnas que haya que leer, estimo que entran entre una y cuatro semanas.

Los datos salen de los datasets públicos de Google BigQuery: crypto\_bitcoin, crypto\_ethereum y crypto\_solana\_mainnet\_us. Las cotizaciones por hora en dólares las tomo de los datos públicos de Binance. Antes de extraer, mido con una ejecución en seco cuántos datos lee la consulta de un día de cada red y con eso fijo la ventana final. También verifico que esa ventana esté completa en las tres redes. Extraigo una sola vez a Parquet y todo el procesamiento posterior lo hago sobre esos archivos, sin volver a consultar BigQuery.

El trabajo mide solo transferencias de la moneda nativa de cada red (BTC, ETH y SOL). Quedan fuera los tokens y las redes de segunda capa de Ethereum.

## 6. Metodología

Extraigo los datos con SQL y los guardo en Parquet, particionados por red y fecha. La transformación la hago con Python y Spark en contenedores Docker. En Solana descarto las transacciones de voto, en Bitcoin estimo el valor transferido descontando el vuelto y en Ethereum separo la comisión en tarifa base y propina.

Para medir la saturación uso la capacidad de cada bloque. En Bitcoin es el peso del bloque sobre el máximo de 4 millones de unidades, y en Solana las unidades de cómputo consumidas sobre el límite de 48 millones vigente en 2024. En Ethereum la comparo contra el objetivo de gas, que es la mitad del límite, porque a partir de ese punto la tarifa base sube automáticamente.

El data warehouse se implementa en PostgreSQL con un modelo en constelación de dos tablas de hechos: una de transacciones (comisión, monto transferido y recursos consumidos) y otra de bloques (cantidad de transacciones, recurso consumido, capacidad del bloque y comisiones totales). Ambas comparten las dimensiones de tiempo, red, tipo de operación y rangos de monto, de comisión y de saturación.

La solución OLAP es relacional (ROLAP): los datos quedan en las tablas de PostgreSQL y el cubo se define sobre ellas en Mondrian, el motor OLAP de Pentaho, que traduce cada consulta del cubo a SQL. Para acelerar las consultas más frecuentes agrego tablas de agregados precalculados, por ejemplo por red y por hora.

Las medidas de la tabla de bloques salen de agregar en el ETL las transacciones de cada bloque, y no todas se pueden agregar de la misma forma. Las trato así:

- Aditivas: cantidad de transacciones, comisiones totales en USD y valor transferido. Se suman sin problema por bloque, hora, día o red.
- Aditivas solo dentro de cada red: el recurso consumido (vbytes en Bitcoin, gas en Ethereum, unidades de cómputo en Solana). Cada red lo mide en una unidad distinta, así que el cubo no lo suma a través de la dimensión red.
- Cocientes: la saturación. Promediar las saturaciones de los bloques puede dar un resultado distinto al real, así que guardo por separado el recurso consumido y la capacidad del bloque (el objetivo de gas en Ethereum). La saturación de cualquier agrupación se calcula como la suma del consumo dividida por la suma de la capacidad.
- No aditivas: la mediana y el percentil 95 de la comisión. La mediana de una hora no se obtiene combinando las medianas de sus bloques, así que no las guardo como medidas sumables. Las calculo con PERCENTILE\_CONT de PostgreSQL sobre la tabla de transacciones, y las de cada red y hora quedan precalculadas en una tabla de agregados.
- La cotización del activo en USD no se agrega: solo se usa en el ETL para convertir cada transacción a dólares.

Sobre el cubo armo un tablero con la comisión mediana y el percentil 95 por red y por hora, la distribución de bloques según su saturación y el valor transferido por rango de monto. Para comparar las redes, estimo en cada una cuánto cambia la comisión mediana cuando cambia la saturación, con una regresión sobre datos por hora.

Espero que la comisión responda menos a la saturación en Solana, porque su tarifa base es fija y solo varía la propina. En Ethereum espero que suba más rápido cuando los bloques superan el objetivo de gas.

## 7. Referencias

- Bartoletti, M., Bracciali, A., Lande, S., & Pompianu, L. (2017). A general framework for blockchain analytics. En *Proceedings of the 1st Workshop on Scalable and Resilient Infrastructures for Distributed Ledgers (SERIAL ‘17)*, artículo 7. ACM. <https://doi.org/10.1145/3152824.3152831>
- Meiklejohn, S., Pomarole, M., Jordan, G., Levchenko, K., McCoy, D., Voelker, G. M., & Savage, S. (2013). A fistful of bitcoins: Characterizing payments among men with no names. En *Proceedings of the 2013 Internet Measurement Conference (IMC ‘13)*. ACM. <https://doi.org/10.1145/2504730.2504747>
- Melnik, S., Gubarev, A., Long, J. J., Romer, G., Shivakumar, S., Tolton, M., & Vassilakis, T. (2010). Dremel: Interactive analysis of web-scale datasets. *Proceedings of the VLDB Endowment, 3*(1–2), 330–339. <https://research.google/pubs/pub36632/>
- Pierro, G. A., & Rocha, H. (2019). The influence factors on Ethereum transaction fees. En *2019 IEEE/ACM 2nd International Workshop on Emerging Trends in Software Engineering for Blockchain (WETSEB)*, 24–31. IEEE. <https://doi.org/10.1109/WETSEB.2019.00010>
- Schneider, J., Gröger, C., Lutsch, A., Schwarz, H., & Mitschang, B. (2024). The Lakehouse: State of the art on concepts and technologies. *SN Computer Science, 5*, 449. <https://doi.org/10.1007/s42979-024-02737-0>
