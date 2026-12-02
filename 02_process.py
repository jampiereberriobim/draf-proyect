import os
from datetime import datetime
from pathlib import Path

import boto3
import duckdb


def obtener_fecha(fecha_str: str) -> datetime:
    return datetime.strptime(fecha_str, "%Y%m%d")


def leer_sql(ruta_sql: Path) -> str:
    with ruta_sql.open("r", encoding="utf-8") as archivo:
        return archivo.read().strip()


def escapar_ruta_sql(ruta: Path) -> str:
    """Escapa una ruta para utilizarla como literal SQL de DuckDB."""
    return str(ruta.resolve()).replace("\\", "/").replace("'", "''")


def exportar_tabla_parquet(con, nombre_tabla: str, ruta_parquet: Path) -> None:
    ruta_parquet.parent.mkdir(parents=True, exist_ok=True)
    ruta_sql = escapar_ruta_sql(ruta_parquet)

    con.execute(
        f"COPY (SELECT * FROM {nombre_tabla}) "
        f"TO '{ruta_sql}' (FORMAT PARQUET, COMPRESSION ZSTD)"
    )

    print(f"✅ Parquet generado: {ruta_parquet}")


def ejecutar_etapa(con, ruta_sql: Path, nombre_tabla: str,
                   fecha: datetime, directorio_salida: Path) -> None:
    sql = leer_sql(ruta_sql)

    # Cada uno de los SQL 01-07 crea una tabla temporal.
    con.execute(sql)

    nombre_archivo = f"{nombre_tabla}_{fecha:%Y%m%d}.parquet"
    ruta_parquet = directorio_salida / nombre_archivo

    exportar_tabla_parquet(con, nombre_tabla, ruta_parquet)


def ejecutar_resultado_final(con, ruta_sql: Path, fecha: datetime,
                             directorio_salida: Path) -> None:
    sql = leer_sql(ruta_sql).rstrip().rstrip(";")

    nombre_archivo = f"RESULTADO_FINAL_{fecha:%Y%m%d}.parquet"
    ruta_parquet = directorio_salida / nombre_archivo
    ruta_parquet.parent.mkdir(parents=True, exist_ok=True)

    ruta_destino = escapar_ruta_sql(ruta_parquet)

    # El último SQL es un SELECT, por eso se exporta directamente.
    con.execute(
        f"COPY ({sql}) TO '{ruta_destino}' "
        f"(FORMAT PARQUET, COMPRESSION ZSTD)"
    )

    print(f"✅ Parquet generado: {ruta_parquet}")


def configurar_aws() -> None:
    session = boto3.Session(profile_name="PDP-ANALYTICS-PROD")
    credentials = session.get_credentials()

    if credentials is None:
        raise RuntimeError("No se encontraron credenciales AWS para el perfil configurado.")

    frozen = credentials.get_frozen_credentials()
    os.environ["AWS_ACCESS_KEY_ID"] = frozen.access_key
    os.environ["AWS_SECRET_ACCESS_KEY"] = frozen.secret_key

    if frozen.token:
        os.environ["AWS_SESSION_TOKEN"] = frozen.token


def main() -> None:
    fecha_str = "20260701"
    fecha = obtener_fecha(fecha_str)

    # Rutas relativas a la ubicación de este archivo Python.
    directorio_base = Path(__file__).resolve().parent
    directorio_sql = directorio_base / "sql" / "32B"
    directorio_salida = directorio_base / "data" / "TEMP" / fecha_str

    configurar_aws()

    con = duckdb.connect()

    try:
        con.execute("INSTALL httpfs;")
        con.execute("LOAD httpfs;")
        con.execute("SET s3_region='us-east-1';")
        con.execute("SET s3_url_style='path';")

        # Orden de ejecución: cada etapa depende de las tablas TEMP
        # generadas por las etapas anteriores. Mantener una sola conexión.
        etapas = [
            ("01_pre_data_trx_from.sql", "PRE_DATA_TRX_FROM"),
            ("02_pre_data_trx_to.sql", "PRE_DATA_TRX_TO"),
            ("03_pre_data_trx.sql", "PRE_DATA_TRX"),
            ("04_data_trx.sql", "DATA_TRX"),
            ("05_trx_acumulado.sql", "TRX_ACUMULADO"),
            ("06_data_agrupados.sql", "DATA_AGRUPADOS"),
            ("07_data_final.sql", "DATA_FINAL"),
        ]

        for archivo_sql, nombre_tabla in etapas:
            ruta_sql = directorio_sql / archivo_sql

            if not ruta_sql.is_file():
                raise FileNotFoundError(f"No existe el SQL: {ruta_sql}")

            print(f"\n▶ Ejecutando {archivo_sql}")
            ejecutar_etapa(
                con=con,
                ruta_sql=ruta_sql,
                nombre_tabla=nombre_tabla,
                fecha=fecha,
                directorio_salida=directorio_salida,
            )

        ruta_final = directorio_sql / "08_resultado_final.sql"

        if not ruta_final.is_file():
            raise FileNotFoundError(f"No existe el SQL: {ruta_final}")

        print("\n▶ Ejecutando 08_resultado_final.sql")
        ejecutar_resultado_final(
            con=con,
            ruta_sql=ruta_final,
            fecha=fecha,
            directorio_salida=directorio_salida,
        )

        print("\n🎉 Proceso completado. Todos los Parquet fueron generados.")

    finally:
        con.close()


if __name__ == "__main__":
    main()
