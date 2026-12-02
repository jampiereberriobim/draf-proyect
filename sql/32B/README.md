# Separación de 32b1.sql — rama 32B_VAL

## Orden de ejecución

Ejecutar en la misma conexión/sesión DuckDB, porque cada etapa genera una tabla temporal:

1. `00_config.sql` — referencia de parámetros.
2. `01_pre_data_trx_from.sql` — sin dependencias.
3. `02_pre_data_trx_to.sql` — sin dependencias; puede correr en paralelo con 01 si se usan sesiones independientes, pero para este flujo secuencial ejecutar ambas en la misma sesión.
4. `03_pre_data_trx.sql` — requiere PRE_DATA_TRX_FROM y PRE_DATA_TRX_TO.
5. `04_data_trx.sql` — requiere PRE_DATA_TRX.
6. `05_trx_acumulado.sql` — requiere DATA_TRX.
7. `06_data_agrupados.sql` — requiere TRX_ACUMULADO.
8. `07_data_final.sql` — requiere DATA_AGRUPADOS.
9. `08_resultado_final.sql` — requiere DATA_FINAL y devuelve EMISOR/TRAMA.

## Consideraciones

- Cada etapa materializa el resultado en una tabla `TEMP` con el mismo nombre que la CTE original.
- Mantener abierta la misma conexión DuckDB durante toda la ejecución. Las tablas TEMP desaparecen al cerrar la conexión.
- Se preservó la lógica, filtros, expresiones, joins y `UNION` de `32b1.sql`; no se aplicaron correcciones funcionales.
- El rango temporal y los paths S3 se mantienen tal como están en el original.
- `00_config.sql` es documentación de parámetros; no debe parametrizarse la consulta automáticamente sin validar el formato de fechas y los paths.

## Validaciones recomendadas

Después de ejecutar cada etapa, revisar volumen:
```sql
SELECT COUNT(*) FROM PRE_DATA_TRX_FROM;
SELECT COUNT(*) FROM PRE_DATA_TRX_TO;
SELECT COUNT(*) FROM PRE_DATA_TRX;
SELECT COUNT(*) FROM DATA_TRX;
SELECT COUNT(*) FROM TRX_ACUMULADO;
SELECT COUNT(*) FROM DATA_AGRUPADOS;
SELECT COUNT(*) FROM DATA_FINAL;
```

Comparar finalmente la salida de `08_resultado_final.sql` contra la ejecución original de `32b1.sql` para el mismo rango.
