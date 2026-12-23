
from pathlib import Path

import geopandas as gpd
import osmnx as ox


PROJECT_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = PROJECT_DIR / "data" / "raw"

PLACE = "Динской район, Краснодарский край, Россия"

ox.settings.use_cache = True
ox.settings.cache_folder = str(PROJECT_DIR / "data" / "cache")
ox.settings.log_console = True
ox.settings.requests_timeout = 180


def save_layer(gdf, filename, geometry_types):
    gdf = gdf[
        gdf.geometry.notna()
        & ~gdf.geometry.is_empty
        & gdf.geom_type.isin(geometry_types)
    ].copy()

    if gdf.empty:
        raise RuntimeError(f"Слой {filename} не содержит объектов")

    gdf = gdf.reset_index()
    gdf = gdf.to_crs(epsg=4326)

    path = DATA_DIR / filename
    gdf.to_file(path, driver="GeoJSON")

    print(f"\nСохранён файл: {filename}")
    print(f"Количество объектов: {len(gdf)}")
    print(f"Типы геометрий: {gdf.geom_type.unique()}")
    print(f"Система координат: {gdf.crs}")

    return gdf


def main():
    DATA_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Административные границы
    print("\n=== Административные границы ===")

    district_path = DATA_DIR / "district.geojson"

    if district_path.exists():
        district = gpd.read_file(district_path)
    else:
        district = ox.geocode_to_gdf(PLACE)
        district.to_file(district_path, driver="GeoJSON")

    boundary = district.geometry.iloc[0]

    # 2. Сельскохозяйственные земли
    print("\n=== Сельскохозяйственные земли ===")

    fields = ox.features_from_polygon(
        boundary,
        tags={"landuse": "farmland"},
    )

    save_layer(
        fields,
        "agricultural_fields.geojson",
        ["Polygon", "MultiPolygon"],
    )

    # 3. Водные объекты
    print("\n=== Водные объекты ===")

    water = ox.features_from_polygon(
        boundary,
        tags={
            "natural": "water",
            "waterway": ["river", "stream", "canal", "ditch", "drain"],
        },
    )

    save_layer(
        water,
        "water_objects.geojson",
        ["Polygon", "MultiPolygon", "LineString", "MultiLineString"],
    )

    # 4. Дорожная сеть
    print("\n=== Дорожная сеть ===")

    roads = ox.features_from_polygon(
        boundary,
        tags={
            "highway": [
                "motorway",
                "trunk",
                "primary",
                "secondary",
                "tertiary",
                "unclassified",
                "residential",
                "service",
                "track",
            ]
        },
    )

    save_layer(
        roads,
        "roads.geojson",
        ["LineString", "MultiLineString"],
    )

    print("\n=== Загрузка завершена ===")


if __name__ == "__main__":
    main()
