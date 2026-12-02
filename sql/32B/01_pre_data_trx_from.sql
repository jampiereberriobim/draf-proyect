-- Etapa 01 | PRE_DATA_TRX_FROM
-- Dependencias: ninguna
-- Fuente: PRE_LOG_TRX en Golden Zone
CREATE OR REPLACE TEMP TABLE PRE_DATA_TRX_FROM AS
SELECT
        TL."Amount" TRANSFER_VALUE,
        TL."TransferID" FIELD7,
        TL."FromID_Mobiquity" AS USER_ID,
        TL."TransactionType" TRX_SERVICE,
        TL."From_Grade" AS GRADE,
        TL."From_BankDomain" AS ISSUER_CODE,
        TL."Currency" PROVIDER_NAME
FROM read_parquet('s3://prd-datalake-golden-zone-637423440311/LOGS_TRANSACCIONES/PRE_LOG_TRX/2026/*/*/*.parquet', union_by_name=true) TL
WHERE CAST(TL."TransferDate" AS DATE) >= DATE '2026-07-01' AND CAST(TL."TransferDate" AS DATE) <= DATE '2026-07-31'
AND TransactionType NOT IN ('CBWREQ', 'CWBREQ')
AND TransactionType NOT LIKE '%FIAT%'
--WHERE CAST(TL."TransferDate" AS DATE) BETWEEN DATE '2026-04-01' AND '2026-04-30';
