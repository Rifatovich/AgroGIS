
import os
from pathlib import Path

import geopandas as gpd
import pandas as pd
import psycopg2
from psycopg2 import sql
from psycopg2.extras import execute_values
from dotenv import load_dotenv
from shapely.geometry import MultiPolygon, MultiLineString
from shapely import make_valid


PROJECT_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = PROJECT_DIR / "data" / "raw"

load_dotenv(PROJECT_DIR / ".env")


def connect():
    return psycopg2.connect(
        host="127.0.0.1",
        port=5433,
        dbname=os.environ["POSTGRES_DB"],
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
    )


def read_layer(filename):
    gdf = gpd.read_file(DATA_DIR / filename)
    return gdf.to_crs(epsg=4326)


def text_value(row, column):
    value = row.get(column)

    if value is None or pd.isna(value):
        return None

    return str(value)


def extract_parts(geom, target_type):
    if geom.is_empty:
        return []

    if geom.geom_type == target_type:
        return [geom]

    if hasattr(geom, "geoms"):
        parts = []

        for part in geom.geoms:
            parts.extend(extract_parts(part, target_type))

        return parts

    return []


def normalize_geometry(geom, target_type):
    if geom is None or geom.is_empty:
        return None

    if not geom.is_valid:
        geom = make_valid(geom)

    parts = extract_parts(geom, target_type)

    if not parts:
        return None

    if target_type == "Polygon":
        result = MultiPolygon(parts)
    else:
        result = MultiLineString(parts)

    if result.is_empty or not result.is_valid:
        raise ValueError("Invalid geometry after normalization")

    return result


def import_district(cur):
    district = read_layer("district.geojson").iloc[0]

    geom = normalize_geometry(
        district.geometry,
        "Polygon",
    )

    cur.execute(
        """
        INSERT INTO agro.districts (osm_id, name, geom)
        VALUES (%s, %s, ST_GeomFromText(%s, 4326))
        RETURNING id
        """,
        (
            int(district["osm_id"]),
            "Динской район",
            geom.wkt,
        ),
    )

    district_id = cur.fetchone()[0]

    print("districts: 1 object imported")

    return district_id, geom


def import_layer(
    cur,
    gdf,
    table,
    district_id,
    boundary,
    target_type,
    attributes,
):
    rows = []
    skipped = 0

    for _, row in gdf.iterrows():
        clipped = row.geometry.intersection(boundary)

        geom = normalize_geometry(
            clipped,
            target_type,
        )

        if geom is None:
            skipped += 1
            continue

        values = [
            district_id,
            int(row["id"]),
            str(row["element"]),
            text_value(row, "name"),
        ]

        for _, source_column in attributes:
            values.append(text_value(row, source_column))

        values.append(geom.wkt)
        rows.append(tuple(values))

    columns = [
        "district_id",
        "osm_id",
        "osm_type",
        "name",
    ]

    columns.extend(
        db_column for db_column, _ in attributes
    )

    columns.append("geom")

    query = sql.SQL(
        "INSERT INTO agro.{} ({}) VALUES %s"
    ).format(
        sql.Identifier(table),
        sql.SQL(", ").join(
            sql.Identifier(column)
            for column in columns
        ),
    )

    template = (
        "("
        + ", ".join(["%s"] * (len(columns) - 1))
        + ", ST_GeomFromText(%s, 4326))"
    )

    if rows:
        execute_values(
            cur,
            query.as_string(cur),
            rows,
            template=template,
            page_size=500,
        )

    print(
        f"{table}: {len(rows)} imported, "
        f"{skipped} skipped"
    )


def main():
    fields = read_layer("agricultural_fields.geojson")
    roads = read_layer("roads.geojson")
    water = read_layer("water_objects.geojson")

    waterways = water[
        water.geom_type.isin(
            ["LineString", "MultiLineString"]
        )
    ]

    water_bodies = water[
        water.geom_type.isin(
            ["Polygon", "MultiPolygon"]
        )
    ]

    conn = connect()

    try:
        with conn:
            with conn.cursor() as cur:

                # Rebuild the dataset on every import.
                cur.execute(
                    """
                    TRUNCATE TABLE
                        agro.agricultural_fields,
                        agro.roads,
                        agro.waterways,
                        agro.water_bodies,
                        agro.districts
                    RESTART IDENTITY
                    """
                )

                district_id, boundary = import_district(cur)

                import_layer(
                    cur,
                    fields,
                    "agricultural_fields",
                    district_id,
                    boundary,
                    "Polygon",
                    [("landuse", "landuse")],
                )

                import_layer(
                    cur,
                    roads,
                    "roads",
                    district_id,
                    boundary,
                    "LineString",
                    [
                        ("highway", "highway"),
                        ("surface", "surface"),
                        ("maxspeed", "maxspeed"),
                    ],
                )

                import_layer(
                    cur,
                    waterways,
                    "waterways",
                    district_id,
                    boundary,
                    "LineString",
                    [("waterway", "waterway")],
                )

                import_layer(
                    cur,
                    water_bodies,
                    "water_bodies",
                    district_id,
                    boundary,
                    "Polygon",
                    [("water_type", "water")],
                )

                cur.execute("ANALYZE")

        print("\nImport completed successfully.")

    finally:
        conn.close()


if __name__ == "__main__":
    main()
