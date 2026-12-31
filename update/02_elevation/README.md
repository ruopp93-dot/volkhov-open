# Великий Новгород — Copernicus GLO-30, исходные высоты

Архив содержит вырезку реальных данных цифровой модели поверхности (DSM), а не обработанный игровой рельеф. Не применяйте её к координатам Godot без геопривязки. Здания/растительность могут влиять на значения DSM; необходимо восстановить уровень грунта, очистить артефакты и отдельно обработать мосты/воду.

- `Novgorod-Copernicus-GLO30.tif`: исходные высоты в метрах Float32. Горизонтальная CRS EPSG:4326, вертикальные высоты Copernicus DEM относятся к EGM2008. 1392 × 1260 пикселей; шаг 1.5″ по долготе и 1″ по широте (около 30 м в этой местности). Фактические края вырезки: запад 30.9997916667°, восток 31.5797916667°, север 58.7001388889°, юг 58.3501388889°. Размер ≈34×39 км. 100% данных валидно; высоты поверхности 11.383–87.909 м, среднее 30.566 м. Это статистика всей вырезки, включая окрестности, не только центральной части города.
- `Novgorod-water-mask.tif`: вырезка исходной маски воды WBM, сопоставленная с тем же растром. Интерпретируйте классы по официальной документации, при необходимости сопоставляйте с OSM береговой линией.

Источник: Copernicus DEM GLO-30 Public (публичный AWS Open Data, релиз 2021), N58 E031. Дата доступа: 2026-12-31. Вырезка без ресэмплинга, GDAL, сжатие DEFLATE.

- https://registry.opendata.aws/copernicus-dem/
- https://dataspace.copernicus.eu/explore-data/data-collections/copernicus-contributing-missions/collections-description/COP-DEM
- https://documentation.dataspace.copernicus.eu/APIs/SentinelHub/Data/DEM/resources/license/License-COPDEM-30.pdf
- https://copernicus-dem-30m.s3.eu-central-1.amazonaws.com/Copernicus_DSM_COG_10_N58_00_E031_00_DEM/Copernicus_DSM_COG_10_N58_00_E031_00_DEM.tif
- https://copernicus-dem-30m.s3.eu-central-1.amazonaws.com/Copernicus_DSM_COG_10_N58_00_E031_00_DEM/AUXFILES/Copernicus_DSM_COG_10_N58_00_E031_00_WBM.tif

Соблюдайте атрибуцию и условия лицензии. Включите точную требуемую лицензией формулировку в проект, а также укажите факт преобразования данных. Изображения зданий и деревьев в DSM не являются детальной картой высот грунта.
