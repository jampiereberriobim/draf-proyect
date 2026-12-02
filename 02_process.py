    
import duckdb
import boto3
import os

from datetime import datetime
from pathlib import Path


def obtener_fecha(fecha_str: str) -> datetime:
    return datetime.strptime(fecha_str, "%Y%m%d")


def leer_sql(ruta_sql: str) -> str:
    with open(ruta_sql, "r", encoding="utf-8") as f:
        return f.read()


def ejecutar_y_guardar(con, ruta_sql: str, fecha: datetime, ruta_salida: str):

    sql = leer_sql(ruta_sql)

    df = con.execute(sql).df()

    Path(ruta_salida).mkdir(parents=True, exist_ok=True)

    nombre_base = Path(ruta_sql).stem
    nombre_archivo = f"{nombre_base}_{fecha.strftime('%Y%m%d')}.parquet"

    ruta_completa = Path(ruta_salida) / nombre_archivo

    df.to_parquet(ruta_completa, index=False)

    print(f"✅ Guardado: {ruta_completa}")


def main():

    fecha_str = "20260701"

    fecha = obtener_fecha(fecha_str)

    ruta_salida = r"data\TEMP"

    # ==========================================
    # AWS SSO Credentials
    # ==========================================

    session = boto3.Session(profile_name="PDP-ANALYTICS-PROD")

    credentials = session.get_credentials().get_frozen_credentials()

    os.environ["AWS_ACCESS_KEY_ID"] = credentials.access_key
    os.environ["AWS_SECRET_ACCESS_KEY"] = credentials.secret_key
    os.environ["AWS_SESSION_TOKEN"] = credentials.token

    # ==========================================
    # DuckDB
    # ==========================================

    con = duckdb.connect()

    con.execute("INSTALL httpfs;")
    con.execute("LOAD httpfs;")

    con.execute("SET s3_region='us-east-1';")
    con.execute("SET s3_url_style='path';")

    archivos_sql = [
        "01_pre_data_trx_from.sql" , 
        "02_pre_data_trx_to.sql"   , 
        "03_pre_data_trx.sql"      , 
        "04_data_trx.sql"          , 
        "05_trx_acumulado.sql"        ,          
        "06_data_agrupados.sql"         ,        
        "07_data_final.sql",         
        "08_resultado_final.sql"
    ]

    for archivo in archivos_sql:
        ejecutar_y_guardar(con, archivo, fecha, ruta_salida)

    con.close()

if __name__ == "__main__":
    main()