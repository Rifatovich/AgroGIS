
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
    byId("field-card").hidden = true;
    byId("field-info").replaceChildren();
}

function showField(feature) {
    byId("field-card").hidden = false;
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
    status.className = properties.is_suitable
        ? "field-status positive"
        : "field-status negative";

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


function createSpatialLayer(url, style, visible, zIndex) {
    const source = new ol.source.Vector();

    const layer = new ol.layer.Vector({
        source: source,
        style: style,
        visible: visible,
        zIndex: zIndex
    });

    let loaded = false;
    let loading = false;

    async function load() {
        if (loaded || loading) return;

        loading = true;

        try {
            const response = await fetch(url);

            if (!response.ok) {
                throw new Error(`HTTP ${response.status}`);
            }

            const data = await response.json();

            const features = new ol.format.GeoJSON().readFeatures(
                data,
                {
                    dataProjection: "EPSG:4326",
                    featureProjection: map.getView().getProjection()
                }
            );

            source.addFeatures(features);
            loaded = true;

        } catch (error) {
            console.error(`Ошибка загрузки ${url}:`, error);
            byId("map-status").textContent =
                `Не удалось загрузить слой: ${url}`;
        } finally {
            loading = false;
        }
    }

    layer.on("change:visible", () => {
        if (layer.getVisible()) {
            load();
        }
    });

    map.addLayer(layer);

    if (visible) {
        load();
    }

    return layer;
}

baseLayer.setZIndex(0);
fieldLayer.setZIndex(10);

const districtLayer = createSpatialLayer(
    "/api/districts/",
    new ol.style.Style({
        stroke: new ol.style.Stroke({
            color: "#354b40",
            width: 2.5,
            lineDash: [8, 5]
        })
    }),
    true,
    50
);

const roadLayer = createSpatialLayer(
    "/api/roads/",
    new ol.style.Style({
        stroke: new ol.style.Stroke({
            color: "#b08b60",
            width: 1.2
        })
    }),
    false,
    30
);

const waterwayLayer = createSpatialLayer(
    "/api/waterways/",
    new ol.style.Style({
        stroke: new ol.style.Stroke({
            color: "#378fbe",
            width: 1.5
        })
    }),
    true,
    40
);

const waterBodyLayer = createSpatialLayer(
    "/api/water-bodies/",
    new ol.style.Style({
        fill: new ol.style.Fill({
            color: "rgba(91, 166, 211, 0.8)"
        }),
        stroke: new ol.style.Stroke({
            color: "#378fbe",
            width: 1
        })
    }),
    true,
    35
);

const bufferLayer = createSpatialLayer(
    "/api/water-buffer/",
    new ol.style.Style({
        fill: new ol.style.Fill({
            color: "rgba(92, 181, 220, 0.30)"
        }),
        stroke: new ol.style.Stroke({
            color: "rgba(55, 143, 190, 0.6)",
            width: 0.8
        })
    }),
    false,
    20
);

const layerControls = [
    ["toggle-district", districtLayer],
    ["toggle-roads", roadLayer],
    ["toggle-waterways", waterwayLayer],
    ["toggle-water-bodies", waterBodyLayer],
    ["toggle-buffer", bufferLayer]
];

layerControls.forEach(([id, layer]) => {
    byId(id).addEventListener("change", (event) => {
        layer.setVisible(event.target.checked);
    });
});

byId("close-field-card").addEventListener(
    "click",
    clearSelection
);