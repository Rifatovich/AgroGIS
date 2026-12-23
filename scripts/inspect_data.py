from pathlib import Path

import geopandas as gpd


PROJECT_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = PROJECT_DIR / "data" / "raw"


def main():
    for path in sorted(DATA_DIR.glob("*.geojson")):
        gdf = gpd.read_file(path)

        print("\n" + "=" * 60)
        print(f"Файл: {path.name}")
        print("=" * 60)

        print(f"Количество объектов: {len(gdf)}")
        print(f"Система координат: {gdf.crs}")
        print(f"Размер файла: {path.stat().st_size / 1024**2:.2f} МБ")

        print("\nТипы геометрий:")
        print(gdf.geom_type.value_counts().to_string())

        print(f"\nПустые геометрии: {gdf.geometry.is_empty.sum()}")
        print(f"Отсутствующие геометрии: {gdf.geometry.isna().sum()}")
        print(f"Невалидные геометрии: {(~gdf.geometry.is_valid).sum()}")

        print("\nАтрибуты:")
        print(", ".join(gdf.columns))


if __name__ == "__main__":
    main()
