CREATE OR REPLACE VIEW "vw_master_transactions_mdw_final" AS 
WITH
  limites AS (
   SELECT
     DATE_ADD('day', 0, current_date) fecha_inicio
   , current_date fecha_fin

) 
, interop_errors AS (
   SELECT
     e.id_transaction_pdp
   , MAX(e.error_code) error_code
   FROM
     (interop_trx_error_part e
   CROSS JOIN limites l)
   WHERE (((e.year > YEAR(l.fecha_inicio)) OR ((e.year = YEAR(l.fecha_inicio)) AND ((e.month > MONTH(l.fecha_inicio)) OR ((e.month = MONTH(l.fecha_inicio)) AND (e.day >= DAY(l.fecha_inicio)))))) AND ((e.year < YEAR(l.fecha_fin)) OR ((e.year = YEAR(l.fecha_fin)) AND ((e.month < MONTH(l.fecha_fin)) OR ((e.month = MONTH(l.fecha_fin)) AND (e.day <= DAY(l.fecha_fin)))))))
   GROUP BY e.id_transaction_pdp
) 
, fiat_errors AS (
   SELECT
     e.id_transaction_pdp
   , MAX(e.error_code) error_code
   FROM
     (trx_error_fiat_part e
   CROSS JOIN limites l)
   WHERE (((e.year > YEAR(l.fecha_inicio)) OR ((e.year = YEAR(l.fecha_inicio)) AND ((e.month > MONTH(l.fecha_inicio)) OR ((e.month = MONTH(l.fecha_inicio)) AND (e.day >= DAY(l.fecha_inicio)))))) AND ((e.year < YEAR(l.fecha_fin)) OR ((e.year = YEAR(l.fecha_fin)) AND ((e.month < MONTH(l.fecha_fin)) OR ((e.month = MONTH(l.fecha_fin)) AND (e.day <= DAY(l.fecha_fin)))))))
   GROUP BY e.id_transaction_pdp
) 
, interop AS (
   SELECT
     CAST(null AS VARCHAR) financial_id
   , t.created_at datetime
   , t.origin_msisdn from_msisdn
   , CAST(null AS VARCHAR) from_profile
   , t.destination_msisdn to_msisdn
   , CAST(null AS VARCHAR) to_profile
   , t.tipo_trx transaction_type
   , TRY_CAST(t.monto AS DOUBLE) amount
   , CAST(null AS VARCHAR) transaction_status_bim
   , CAST(null AS VARCHAR) transaction_status_cb
   , t.id_reversal reversal_bim
   , CAST(null AS VARCHAR) reversal_mobiquity
   , CAST(null AS VARCHAR) id_compartamos_banco
   , CAST(null AS VARCHAR) from_cuenta_ahorro_cb
   , CAST(null AS VARCHAR) to_cuenta_ahorro_cb
   , CAST(t.id_transaction_core_pdp AS VARCHAR) id_mobiquity
   , t.id_transaction_external
   , CAST(null AS VARCHAR) nombre_empresa
   , CAST(null AS VARCHAR) codigo_producto
   , CAST(null AS VARCHAR) codigo_pago
   , t.id_transaction_pdp
   , CAST(null AS VARCHAR) transaction_type_niubiz
   , CAST(null AS VARCHAR) transaction_state_niubiz
   , 'DE' tipo_billetera
   , CAST(null AS VARCHAR) llave_identificador
   , CAST(null AS VARCHAR) estado_proveedor
   , CAST(null AS VARCHAR) fecha_inyeccion
   , CAST(null AS VARCHAR) referencia
   , CAST(null AS VARCHAR) id_bim_tercero
   , (CASE WHEN (e.error_code IS NOT NULL) THEN 'FAILED' WHEN (NULLIF(trim(BOTH FROM t.id_reversal), '') IS NOT NULL) THEN 'COMPLETED_REVERSAL' ELSE 'COMPLETED' END) interop_status
   , (CASE WHEN (e.error_code IS NOT NULL) THEN 'Fallido' ELSE 'Aprobado' END) estado
   , t.updated_at
   FROM
     ((interop_trx_part t
   CROSS JOIN limites l)
   LEFT JOIN interop_errors e ON (t.id_transaction_pdp = e.id_transaction_pdp))
   WHERE (((t.year > YEAR(l.fecha_inicio)) OR ((t.year = YEAR(l.fecha_inicio)) AND ((t.month > MONTH(l.fecha_inicio)) OR ((t.month = MONTH(l.fecha_inicio)) AND (t.day >= DAY(l.fecha_inicio)))))) AND ((t.year < YEAR(l.fecha_fin)) OR ((t.year = YEAR(l.fecha_fin)) AND ((t.month < MONTH(l.fecha_fin)) OR ((t.month = MONTH(l.fecha_fin)) AND (t.day <= DAY(l.fecha_fin)))))))
) 
, flujo_sesion AS (
   SELECT fs.*
   FROM
     (flujo_sesion_part fs
   CROSS JOIN limites l)
   WHERE (((fs.year > YEAR(l.fecha_inicio)) OR ((fs.year = YEAR(l.fecha_inicio)) AND ((fs.month > MONTH(l.fecha_inicio)) OR ((fs.month = MONTH(l.fecha_inicio)) AND (fs.day >= DAY(l.fecha_inicio)))))) AND ((fs.year < YEAR(l.fecha_fin)) OR ((fs.year = YEAR(l.fecha_fin)) AND ((fs.month < MONTH(l.fecha_fin)) OR ((fs.month = MONTH(l.fecha_fin)) AND (fs.day <= DAY(l.fecha_fin)))))))
) 
, fiat AS (
   SELECT
     t.id_transaction_pdp financial_id
   , t.created_at datetime
   , t.origin_msisdn from_msisdn
   , CAST(null AS VARCHAR) from_profile
   , t.destination_msisdn to_msisdn
   , CAST(null AS VARCHAR) to_profile
   , t.tipo_trx transaction_type
   , TRY_CAST(t.monto AS DOUBLE) amount
   , CAST(null AS VARCHAR) transaction_status_bim
   , CAST(null AS VARCHAR) transaction_status_cb
   , t.id_reversal reversal_bim
   , CAST(null AS VARCHAR) reversal_mobiquity
   , t.id_transaction_cb id_compartamos_banco
   , fs.from_account_number_cb from_cuenta_ahorro_cb
   , fs.to_account_number_cb to_cuenta_ahorro_cb
   , CAST(t.id_transaction_core_pdp AS VARCHAR) id_mobiquity
   , t.id_transaction_external
   , CAST(null AS VARCHAR) nombre_empresa
   , CAST(null AS VARCHAR) codigo_producto
   , CAST(null AS VARCHAR) codigo_pago
   , t.id_transaction_pdp
   , CAST(null AS VARCHAR) transaction_type_niubiz
   , CAST(null AS VARCHAR) transaction_state_niubiz
   , 'FIAT' tipo_billetera
   , CAST(null AS VARCHAR) llave_identificador
   , CAST(null AS VARCHAR) estado_proveedor
   , CAST(null AS VARCHAR) fecha_inyeccion
   , CAST(null AS VARCHAR) referencia
   , CAST(null AS VARCHAR) id_bim_tercero
   , (CASE WHEN (e.error_code IS NOT NULL) THEN 'FAILED' WHEN (NULLIF(trim(BOTH FROM t.id_reversal), '') IS NOT NULL) THEN 'COMPLETED_REVERSAL' ELSE 'COMPLETED' END) interop_status
   , (CASE WHEN (e.error_code IS NOT NULL) THEN 'Fallido' ELSE 'Aprobado' END) estado
   , t.updated_at
   FROM
     (((trx_fiat_part t
   CROSS JOIN limites l)
   LEFT JOIN fiat_errors e ON (t.id_transaction_pdp = e.id_transaction_pdp))
   LEFT JOIN flujo_sesion fs ON (t.session = fs.session))
   WHERE (((t.year > YEAR(l.fecha_inicio)) OR ((t.year = YEAR(l.fecha_inicio)) AND ((t.month > MONTH(l.fecha_inicio)) OR ((t.month = MONTH(l.fecha_inicio)) AND (t.day >= DAY(l.fecha_inicio)))))) AND ((t.year < YEAR(l.fecha_fin)) OR ((t.year = YEAR(l.fecha_fin)) AND ((t.month < MONTH(l.fecha_fin)) OR ((t.month = MONTH(l.fecha_fin)) AND (t.day <= DAY(l.fecha_fin)))))))
) 
, claro_raw AS (
   SELECT
     p.*
   , TRY(JSON_PARSE(REPLACE(p.input_body, '''', '"'))) body_json
   FROM
     (pdp_payment_claro_part p
   CROSS JOIN limites l)
   WHERE (((p.year > YEAR(l.fecha_inicio)) OR ((p.year = YEAR(l.fecha_inicio)) AND ((p.month > MONTH(l.fecha_inicio)) OR ((p.month = MONTH(l.fecha_inicio)) AND (p.day >= DAY(l.fecha_inicio)))))) AND ((p.year < YEAR(l.fecha_fin)) OR ((p.year = YEAR(l.fecha_fin)) AND ((p.month < MONTH(l.fecha_fin)) OR ((p.month = MONTH(l.fecha_fin)) AND (p.day <= DAY(l.fecha_fin)))))))
) 
, claro AS (
   SELECT
     p.field7 financial_id
   , p.created_at datetime
   , p.msisdn_operator from_msisdn
   , CAST(null AS VARCHAR) from_profile
   , (CASE WHEN (p.flow_payment = 'RECARGA') THEN JSON_EXTRACT_SCALAR(p.body_json, '$.msisdn') WHEN (p.flow_payment = 'POSTPAGO') THEN CONCAT('51', JSON_EXTRACT_SCALAR(p.body_json, '$.referenciaDeuda')) END) to_msisdn
   , CAST(null AS VARCHAR) to_profile
   , p.flow_payment transaction_type
   , (TRY_CAST(JSON_EXTRACT_SCALAR(p.body_json, '$.monto') AS DOUBLE) / 1E0) amount
   , 'COMPLETED' transaction_status_bim
   , 'COMPLETED' transaction_status_cb
   , p.id_reversal reversal_bim
   , CAST(null AS VARCHAR) reversal_mobiquity
   , CAST(null AS VARCHAR) id_compartamos_banco
   , CAST(null AS VARCHAR) from_cuenta_ahorro_cb
   , CAST(null AS VARCHAR) to_cuenta_ahorro_cb
   , p.id_core_transaction id_mobiquity
   , CAST(null AS VARCHAR) id_transaction_external
   , 'CLARO' nombre_empresa
   , 'CLARO' codigo_producto
   , p.code_payment codigo_pago
   , CAST(null AS VARCHAR) id_transaction_pdp
   , CAST(null AS VARCHAR) transaction_type_niubiz
   , CAST(null AS VARCHAR) transaction_state_niubiz
   , 'DE' tipo_billetera
   , CAST(null AS VARCHAR) llave_identificador
   , CAST(null AS VARCHAR) estado_proveedor
   , CAST(null AS VARCHAR) fecha_inyeccion
   , CAST(null AS VARCHAR) referencia
   , CAST(null AS VARCHAR) id_bim_tercero
   , CAST(null AS VARCHAR) interop_status
   , (CASE WHEN (status = 'COMPLETED') THEN 'Aprobado' ELSE 'Fallido' END) estado
   , p.updated_at
   FROM
     claro_raw p
) 
, bitel_raw AS (
   SELECT
     p.*
   , TRY(JSON_PARSE(REPLACE(p.input_body, '''', '"'))) body_json
   FROM
     (pdp_payment_bitel_part p
   CROSS JOIN limites l)
   WHERE (((p.year > YEAR(l.fecha_inicio)) OR ((p.year = YEAR(l.fecha_inicio)) AND ((p.month > MONTH(l.fecha_inicio)) OR ((p.month = MONTH(l.fecha_inicio)) AND (p.day >= DAY(l.fecha_inicio)))))) AND ((p.year < YEAR(l.fecha_fin)) OR ((p.year = YEAR(l.fecha_fin)) AND ((p.month < MONTH(l.fecha_fin)) OR ((p.month = MONTH(l.fecha_fin)) AND (p.day <= DAY(l.fecha_fin)))))))
) 
, bitel AS (
   SELECT
     p.field7 financial_id
   , p.created_at datetime
   , p.msisdn_operator from_msisdn
   , CAST(null AS VARCHAR) from_profile
   , (CASE WHEN (LENGTH(JSON_EXTRACT_SCALAR(p.body_json, '$.msisdn')) < 11) THEN CONCAT('51', JSON_EXTRACT_SCALAR(p.body_json, '$.msisdn')) ELSE JSON_EXTRACT_SCALAR(p.body_json, '$.msisdn') END) to_msisdn
   , CAST(null AS VARCHAR) to_profile
   , p.flow_payment transaction_type
   , (TRY_CAST(JSON_EXTRACT_SCALAR(p.body_json, '$.tran_amount') AS DOUBLE) / 1E0) amount
   , 'COMPLETED' transaction_status_bim
   , 'COMPLETED' transaction_status_cb
   , p.id_reversal reversal_bim
   , CAST(null AS VARCHAR) reversal_mobiquity
   , CAST(null AS VARCHAR) id_compartamos_banco
   , CAST(null AS VARCHAR) from_cuenta_ahorro_cb
   , CAST(null AS VARCHAR) to_cuenta_ahorro_cb
   , p.id_core_transaction id_mobiquity
   , CAST(null AS VARCHAR) id_transaction_external
   , 'BITEL' nombre_empresa
   , 'BITEL' codigo_producto
   , p.code_payment codigo_pago
   , CAST(null AS VARCHAR) id_transaction_pdp
   , CAST(null AS VARCHAR) transaction_type_niubiz
   , CAST(null AS VARCHAR) transaction_state_niubiz
   , 'DE' tipo_billetera
   , CAST(null AS VARCHAR) llave_identificador
   , CAST(null AS VARCHAR) estado_proveedor
   , CAST(null AS VARCHAR) fecha_inyeccion
   , CAST(null AS VARCHAR) referencia
   , CAST(null AS VARCHAR) id_bim_tercero
   , CAST(null AS VARCHAR) interop_status
   , (CASE WHEN (status = 'COMPLETED') THEN 'Aprobado' ELSE 'Fallido' END) estado
   , p.updated_at
   FROM
     bitel_raw p
) 
, bitel_fiat_raw AS (
   SELECT
     p.*
   , TRY(JSON_PARSE(REPLACE(p.input_body, '''', '"'))) body_json
   FROM
     (pdp_payment_bitel_fiat_part p
   CROSS JOIN limites l)
   WHERE (((p.year > YEAR(l.fecha_inicio)) OR ((p.year = YEAR(l.fecha_inicio)) AND ((p.month > MONTH(l.fecha_inicio)) OR ((p.month = MONTH(l.fecha_inicio)) AND (p.day >= DAY(l.fecha_inicio)))))) AND ((p.year < YEAR(l.fecha_fin)) OR ((p.year = YEAR(l.fecha_fin)) AND ((p.month < MONTH(l.fecha_fin)) OR ((p.month = MONTH(l.fecha_fin)) AND (p.day <= DAY(l.fecha_fin)))))))
) 
, bitel_fiat AS (
   SELECT
     p.field7 financial_id
   , p.created_at datetime
   , p.msisdn_operator from_msisdn
   , CAST(null AS VARCHAR) from_profile
   , (CASE WHEN (LENGTH(JSON_EXTRACT_SCALAR(p.body_json, '$.recarga')) < 11) THEN CONCAT('51', JSON_EXTRACT_SCALAR(p.body_json, '$.recarga')) ELSE JSON_EXTRACT_SCALAR(p.body_json, '$.recarga') END) to_msisdn
   , CAST(null AS VARCHAR) to_profile
   , p.flow_payment transaction_type
   , (TRY_CAST(JSON_EXTRACT_SCALAR(p.body_json, '$.monto') AS DOUBLE) / 1E0) amount
   , 'COMPLETED' transaction_status_bim
   , 'COMPLETED' transaction_status_cb
   , p.id_reversal reversal_bim
   , CAST(null AS VARCHAR) reversal_mobiquity
   , p.id_transaction_cb id_compartamos_banco
   , p.from_account_number from_cuenta_ahorro_cb
   , p.to_account_number to_cuenta_ahorro_cb
   , p.id_core_transaction id_mobiquity
   , CAST(null AS VARCHAR) id_transaction_external
   , 'BITEL' nombre_empresa
   , 'BITEL' codigo_producto
   , p.code_payment codigo_pago
   , p.id_transaction_pdp
   , CAST(null AS VARCHAR) transaction_type_niubiz
   , CAST(null AS VARCHAR) transaction_state_niubiz
   , 'FIAT' tipo_billetera
   , CAST(null AS VARCHAR) llave_identificador
   , CAST(null AS VARCHAR) estado_proveedor
   , CAST(null AS VARCHAR) fecha_inyeccion
   , CAST(null AS VARCHAR) referencia
   , CAST(null AS VARCHAR) id_bim_tercero
   , CAST(null AS VARCHAR) interop_status
   , (CASE WHEN (status = 'COMPLETED') THEN 'Aprobado' ELSE 'Fallido' END) estado
   , p.updated_at
   FROM
     bitel_fiat_raw p
) 
, movistar_raw AS (
   SELECT
     p.*
   , TRY(JSON_PARSE(REPLACE(p.input_body, '''', '"'))) body_json
   FROM
     (pdp_payment_movistar_part p
   CROSS JOIN limites l)
   WHERE (((p.year > YEAR(l.fecha_inicio)) OR ((p.year = YEAR(l.fecha_inicio)) AND ((p.month > MONTH(l.fecha_inicio)) OR ((p.month = MONTH(l.fecha_inicio)) AND (p.day >= DAY(l.fecha_inicio)))))) AND ((p.year < YEAR(l.fecha_fin)) OR ((p.year = YEAR(l.fecha_fin)) AND ((p.month < MONTH(l.fecha_fin)) OR ((p.month = MONTH(l.fecha_fin)) AND (p.day <= DAY(l.fecha_fin)))))))
) 
, movistar AS (
   SELECT
     PM.field7 financial_id
   , CAST(PM.created_at AS timestamp) DateTime
   , PM.msisdn_operator from_msisdn
   , null from_profile
   , (CASE WHEN (LENGTH(trim(BOTH FROM CAST(REPLACE(JSON_EXTRACT_SCALAR(TRY(json_parse(REPLACE(PM.input_body, '''', '"'))), '$.datos_privados_adicionales'), '"', '') AS VARCHAR))) < 11) THEN concat('51', trim(BOTH FROM CAST(REPLACE(JSON_EXTRACT_SCALAR(TRY(json_parse(REPLACE(PM.input_body, '''', '"'))), '$.datos_privados_adicionales'), '"', '') AS VARCHAR))) ELSE trim(BOTH FROM CAST(REPLACE(JSON_EXTRACT_SCALAR(TRY(json_parse(REPLACE(PM.input_body, '''', '"'))), '$.datos_privados_adicionales'), '"', '') AS VARCHAR)) END) to_msisdn
   , null to_profile
   , PM.flow_payment transaction_type
   , (CAST(REPLACE(JSON_EXTRACT_SCALAR(TRY(json_parse(REPLACE(PM.input_body, '''', '"'))), '$.importe_en_moneda_de_la_transaccion'), '"', '') AS DOUBLE) / 1E0) amount
   , 'COMPLETED' transaction_status_bim
   , 'COMPLETED' transaction_status_cb
   , PM.id_reversal reversal_bim
   , CAST(null AS VARCHAR) reversal_mobiquity
   , CAST(null AS VARCHAR) id_compartamos_banco
   , CAST(null AS VARCHAR) from_cuenta_ahorro_cb
   , CAST(null AS VARCHAR) to_cuenta_ahorro_cb
   , PM.id_core_transaction id_mobiquity
   , CAST(null AS VARCHAR) id_transaction_external
   , 'MOVISTAR' nombre_empresa
   , 'MOVISTAR' codigo_producto
   , PM.code_payment codigo_pago
   , CAST(null AS VARCHAR) id_transaction_pdp
   , CAST(null AS VARCHAR) transaction_type_niubiz
   , CAST(null AS VARCHAR) transaction_state_niubiz
   , 'DE' tipo_billetera
   , CAST(null AS VARCHAR) llave_identificador
   , CAST(null AS VARCHAR) estado_proveedor
   , CAST(null AS VARCHAR) Fecha_inyeccion
   , CAST(null AS VARCHAR) Referencia
   , CAST(null AS VARCHAR) Id_Bim_Tercero
   , CAST(null AS VARCHAR) interop_status
   , (CASE WHEN (status = 'COMPLETED') THEN 'Aprobado' ELSE 'Fallido' END) estado
   , updated_at
   FROM
     movistar_raw PM
) 
, consolidado AS (
   SELECT
     *
   , 'INTEROP' source
   FROM
     interop
UNION ALL    SELECT
     *
   , 'FIAT' source
   FROM
     fiat
UNION ALL    SELECT
     *
   , 'PDP_CLARO' source
   FROM
     claro
UNION ALL    SELECT
     *
   , 'PDP_BITEL' source
   FROM
     bitel
UNION ALL    SELECT
     *
   , 'PDP_BITEL_FIAT' source
   FROM
     bitel_fiat
UNION ALL    SELECT
     *
   , 'PDP_MOVISTAR' source
   FROM
     movistar
) 
SELECT
  financial_id
, datetime
, from_msisdn
, from_profile
, to_msisdn
, to_profile
, transaction_type
, amount
, transaction_status_bim
, transaction_status_cb
, reversal_bim
, reversal_mobiquity
, id_compartamos_banco
, from_cuenta_ahorro_cb
, to_cuenta_ahorro_cb
, id_mobiquity
, id_transaction_external
, nombre_empresa
, codigo_producto
, codigo_pago
, id_transaction_pdp
, transaction_type_niubiz
, transaction_state_niubiz
, tipo_billetera
, llave_identificador
, estado_proveedor
, fecha_inyeccion
, referencia
, id_bim_tercero
, interop_status
, estado
, updated_at
, source
FROM
  consolidado
