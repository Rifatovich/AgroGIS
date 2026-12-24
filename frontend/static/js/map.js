
const byId = (id) => document.getElementById(id);

const number = (value, digits = 0) =>
    value == null
        ? "—"
        : Number(value).toLocaleString("ru-RU", {
            maximumFractionDigits: digits
        });

const baseLayer = new ol.layer.Tile({
    source: new ol.source.OSM()
});

const fieldSource = new ol.source.Vector();

const suitableStyle = new ol.style.Style({
    fill: new ol.style.Fill({
        color: "rgba(56, 124, 75, 0.82)"
    }),
    stroke: new ol.style.Stroke({
        color: "#245c35",
        width: 0.8
    })
});

const otherStyle = new ol.style.Style({
    fill: new ol.style.Fill({
        color: "rgba(182, 213, 156, 0.75)"
    }),
    stroke: new ol.style.Stroke({
        color: "#829d70",
        width: 0.8
    })
});

const selectedStyle = new ol.style.Style({
    fill: new ol.style.Fill({
        color: "rgba(234, 187, 69, 0.55)"
    }),
    stroke: new ol.style.Stroke({
        color: "#d99b18",
        width: 3
    })
});

let selectedField = null;
let currentFilter = "all";

const fieldLayer = new ol.layer.Vector({
    source: fieldSource,
    style: (feature) => {
        const suitable = feature.get("is_suitable");

        if (currentFilter === "suitable" && !suitable) {
            return null;
        }

        if (currentFilter === "other" && suitable) {
            return null;
        }

        if (feature === selectedField) {
            return selectedStyle;
        }

        return suitable ? suitableStyle : otherStyle;
    }
});

const map = new ol.Map({
    target: "map",
    layers: [baseLayer, fieldLayer],
    view: new ol.View({
        center: ol.proj.fromLonLat([39.23, 45.22]),
        zoom: 10
    })
});

map.addControl(new ol.control.ScaleLine());

function fitFields() {
    if (fieldSource.getFeatures().length > 0) {
        map.getView().fit(fieldSource.getExtent(), {
            padding: [55, 55, 55, 55],
            duration: 600,
            maxZoom: 13
        });
    }
}

function updateStats(features) {
    const total = features.length;

    const suitable = features.filter(
        feature => feature.get("is_suitable")
    ).length;

    const area = features.reduce(
        (sum, feature) =>
            sum + Number(feature.get("area_ha") || 0),
        0
    );

    byId("total-fields").textContent = number(total);
    byId("suitable-fields").textContent = number(suitable);
    byId("total-area").textContent = number(area);

    byId("suitable-percent").textContent =
        total ? number(suitable / total * 100, 2) + "%" : "0%";
}

async function loadFields() {
    try {
        const response = await fetch("/api/fields/");

        if (!response.ok) {
            throw new Error(`HTTP ${response.status}`);
        }

        const data = await response.json();

        const features = new ol.format.GeoJSON().readFeatures(data, {
            dataProjection: "EPSG:4326",
            featureProjection: map.getView().getProjection()
        });

        fieldSource.clear();
        fieldSource.addFeatures(features);

        updateStats(features);
        fitFields();

        byId("map-status").textContent =
            `Загружено полей: ${number(features.length)}`;

    } catch (error) {
        console.error(error);

        byId("map-status").textContent =
            "Ошибка загрузки пространственных данных";
    }
}

function clearSelection() {
    selectedField = null;
    fieldLayer.changed();

    byId("field-info").textContent =
        "Выберите поле на карте для просмотра характеристик.";
}

function showField(feature) {
    const properties = feature.getProperties();
    const panel = byId("field-info");

    panel.replaceChildren();

    const heading = document.createElement("h4");
    heading.textContent = `Поле №${properties.field_id}`;
    panel.appendChild(heading);

    const rows = [
        ["Площадь", properties.area_ha, "га"],
        ["До дороги", properties.road_distance_m, "м"],
        ["До воды", properties.water_distance_m, "м"],
        ["В буферной зоне", properties.water_buffer_area_ha, "га"],
        ["Доля в буферной зоне", properties.water_buffer_percent, "%"]
    ];

    rows.forEach(([label, value, unit]) => {
        const row = document.createElement("div");
        row.className = "field-row";

        const name = document.createElement("span");
        name.textContent = label;

        const result = document.createElement("strong");
        result.textContent = value == null
            ? "—"
            : `${number(value, 2)} ${unit}`;

        row.append(name, result);
        panel.appendChild(row);
    });

    const status = document.createElement("span");
    status.className = "field-status";

    status.textContent = properties.is_suitable
        ? "Соответствует критериям"
        : "Не соответствует критериям";

    panel.appendChild(status);
}

map.on("singleclick", (event) => {
    const feature = map.forEachFeatureAtPixel(
        event.pixel,
        item => item,
        {
            layerFilter: layer => layer === fieldLayer
        }
    );

    if (!feature) {
        clearSelection();
        return;
    }

    selectedField = feature;
    fieldLayer.changed();
    showField(feature);
});

map.on("pointermove", (event) => {
    if (event.dragging) return;

    const hit = map.hasFeatureAtPixel(event.pixel, {
        layerFilter: layer => layer === fieldLayer
    });

    map.getTargetElement().style.cursor = hit ? "pointer" : "";
});

byId("toggle-basemap").addEventListener("change", (event) => {
    baseLayer.setVisible(event.target.checked);
});

byId("toggle-fields").addEventListener("change", (event) => {
    fieldLayer.setVisible(event.target.checked);

    if (!event.target.checked) {
        clearSelection();
    }
});

byId("field-filter").addEventListener("change", (event) => {
    currentFilter = event.target.value;
    clearSelection();
});

byId("reset-view").addEventListener("click", fitFields);

loadFields();
