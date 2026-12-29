-- Valores fijos de las dimensiones: son parte del modelo, no datos extraídos.

INSERT INTO dw.dim_red VALUES
    (1, 'Bitcoin',  'BTC', 'UTXO',    'vbytes',              '1.000.000 vbytes (4 millones de unidades de peso)'),
    (2, 'Ethereum', 'ETH', 'Cuentas', 'gas',                 'Objetivo de gas: la mitad del límite de cada bloque'),
    (3, 'Solana',   'SOL', 'Cuentas', 'unidades de cómputo', '48.000.000 de unidades de cómputo, límite vigente en 2024');

INSERT INTO dw.dim_tipo_operacion VALUES
    (0, 'No determinado',                    'Los datos extraídos no permiten clasificarla'),
    (1, 'Transferencia nativa',              'Solo mueve la moneda nativa de la red'),
    (2, 'Interacción con contrato o programa', 'Ejecuta código de un contrato (Ethereum) o programa (Solana)'),
    (3, 'Creación de contrato',              'Despliega un contrato nuevo (Ethereum)');

-- Cortes provisorios: se revisan cuando estén los datos reales.
-- '[' incluye el extremo, '(' lo excluye y un extremo vacío no tiene límite.
INSERT INTO dw.dim_rango_monto VALUES
    (0, 'Sin valor transferido',   '[0,0]'),
    (1, 'Hasta 10 USD',            '(0,10)'),
    (2, '10 a 100 USD',            '[10,100)'),
    (3, '100 a 1.000 USD',         '[100,1000)'),
    (4, '1.000 a 10.000 USD',      '[1000,10000)'),
    (5, '10.000 a 100.000 USD',    '[10000,100000)'),
    (6, '100.000 a 1.000.000 USD', '[100000,1000000)'),
    (7, '1.000.000 USD o más',     '[1000000,)');

INSERT INTO dw.dim_rango_comision VALUES
    (0, 'Sin comisión',        '[0,0]'),
    (1, 'Hasta 0,001 USD',     '(0,0.001)'),
    (2, '0,001 a 0,01 USD',    '[0.001,0.01)'),
    (3, '0,01 a 0,10 USD',     '[0.01,0.1)'),
    (4, '0,10 a 1 USD',        '[0.1,1)'),
    (5, '1 a 10 USD',          '[1,10)'),
    (6, '10 a 100 USD',        '[10,100)'),
    (7, '100 USD o más',       '[100,)');

INSERT INTO dw.dim_rango_saturacion VALUES
    (1, '0 a 25 %',     '[0,0.25)'),
    (2, '25 a 50 %',    '[0.25,0.5)'),
    (3, '50 a 75 %',    '[0.5,0.75)'),
    (4, '75 a 95 %',    '[0.75,0.95)'),
    (5, '95 a 100 %',   '[0.95,1]'),
    (6, '100 a 150 %',  '(1,1.5)'),
    (7, '150 % o más',  '[1.5,)');
