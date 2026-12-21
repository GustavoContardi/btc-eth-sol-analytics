# Decisiones de diseño

Registro de las decisiones del trabajo, con su motivo. Las marcadas como **desvío** cambian algo de la propuesta aprobada y hay que contárselas al profesor.

## Tomadas

| # | Fecha | Decisión | Motivo |
|---|---|---|---|
| 1 | 2026-12-21 | **Desvío.** DuckDB en lugar de Spark para pasar de raw a staging | Todo corre en una sola máquina, sin nodos entre los que repartir el trabajo. DuckDB lee Parquet por columnas, usa disco si falta memoria y permite escribir el ETL en SQL |
| 2 | 2026-12-21 | El presupuesto de 1 TiB es el cupo gratuito mensual de BigQuery | Permite hacer las pruebas en un mes y la extracción completa en el siguiente |
| 3 | 2026-12-21 | En Solana se prioriza el valor transferido por sobre una ventana más larga | Sin ese dato no se puede comparar el valor transferido entre las tres redes |
| 4 | 2026-12-21 | El valor de Solana se aproxima sumando los aumentos de saldo de cada transacción | Evita leer las cuentas, que es más caro. Limitación: incluye movimientos internos de los programas |
| 5 | 2026-12-21 | Los votos de Solana se reconocen por consumir 2.100 unidades de cómputo y pagar 5.000 o 10.000 lamports | Usa columnas que ya se leen. Es una heurística: falta validarla con una muestra |
| 6 | 2026-12-21 | En Bitcoin es vuelto la salida que vuelve a una dirección de entrada | La heurística de Meiklejohn et al. necesita el historial de direcciones, que queda fuera de la ventana. Limitación: sobrestima el valor si el vuelto va a una dirección nueva |
| 7 | 2026-12-21 | Las transacciones fallidas se incluyen, con una marca | También pagan comisión y ocupan lugar en el bloque |
| 8 | 2026-12-21 | Solo el servicio `extraccion` recibe credenciales de Google | El resto del proceso no puede consultar BigQuery por error |

## Pendientes

| Tema | Quién decide | Propuesta |
|---|---|---|
| **Desvío.** Dimensiones compartidas entre las dos tablas de hechos | Profesor | Compartir solo tiempo, red y rango de saturación. Un bloque contiene muchos tipos de operación y rangos de monto y de comisión: agregarlos cambiaría la granularidad y repetiría la capacidad del bloque |
| Relación entre saturación y comisión (objetivo 5) | Profesor | Se define más adelante |
| Ventana final de extracción | Alumno | Se fija después de los dry runs y del día piloto |
| Cortes de los rangos de monto, comisión y saturación | Alumno | Se definen al ver los datos |
