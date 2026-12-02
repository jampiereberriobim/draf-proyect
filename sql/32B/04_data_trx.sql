-- Etapa 04 | DATA_TRX
-- Dependencias: 03_pre_data_trx.sql
-- Fuentes adicionales: USER_PROFILE_ORA y KYC_DETAILS_ORA
CREATE OR REPLACE TEMP TABLE DATA_TRX AS
SELECT
                UP.USER_ID,
                KD.ID_TYPE AS TDOCUMENTO,
                MTH.TRANSFER_VALUE,
                MTH.FIELD7,
                MTH.ISSUER_CODE AS EMISOR,
                CASE
                        WHEN MTH.PROVIDER_NAME='Soles' THEN 'PEN'
                        ELSE 'OTHER'
                END AS MONEDA,
                CASE
                        WHEN UPPER(MTH.GRADE) = 'NORMAL ACCOUNT PROFILE' THEN 'SIMPLIFICADA'
                        WHEN UPPER(MTH.GRADE) = 'NORMAL GENERAL ACCOUNT PROFILE' THEN 'GENERAL'
                        ELSE ''
                END AS TIPO_CUENTA,
                CASE
                        WHEN MTH.TRX_SERVICE IN ('CASH_IN','DEPOSIT') AND MTH.GRADE IN ('NORMAL ACCOUNT PROFILE','NORMAL GENERAL ACCOUNT PROFILE') THEN 'CONVERSION'
                        WHEN MTH.TRX_SERVICE IN ('TRANSFER','EXTERNAL_PAYMENT','PAYMENT','BATCH_TRANSFER','REVERSAL_BATCH_TRANSFER') 
                                                 AND MTH.GRADE IN ('NORMAL ACCOUNT PROFILE','NORMAL GENERAL ACCOUNT PROFILE') THEN 'TRANSFERENCIAS'
                        WHEN MTH.TRX_SERVICE IN ('CASH_OUT','TRANSFER_TO_ANY_BANK_ACCOUNT','CASH_OUT_ATM')  
                                                AND MTH.GRADE IN ('NORMAL ACCOUNT PROFILE','NORMAL GENERAL ACCOUNT PROFILE') THEN 'RECONVERSION'
                        WHEN MTH.TRX_SERVICE IN ('REVERSAL','ADJUSTMENT','REFUND')  AND MTH.GRADE IN ('NORMAL ACCOUNT PROFILE','NORMAL GENERAL ACCOUNT PROFILE') THEN 'OTROS'
                        ELSE ''
                END AS TIPO_MOVIMIENTO
        FROM PRE_DATA_TRX MTH
        INNER JOIN read_parquet('s3://prd-datalake-silver-zone-637423440311/PDP_PROD10_MAINDB/USER_PROFILE_ORA/consolidado_puro.parquet', union_by_name=true) UP
    ON MTH.USER_ID = UP.USER_ID
INNER JOIN read_parquet('s3://prd-datalake-silver-zone-637423440311/PDP_PROD10_MAINDB/KYC_DETAILS_ORA/consolidado_puro.parquet', union_by_name=true) KD
    ON UP.KYC_ID = KD.KYC_ID
    WHERE COALESCE(UP.ATTR10,'vaci') <> 'FIAT';
