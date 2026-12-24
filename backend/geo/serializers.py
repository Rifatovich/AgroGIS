import json

from rest_framework import serializers

from .models import FieldAnalysis


class FieldAnalysisSerializer(serializers.ModelSerializer):
    is_suitable = serializers.BooleanField(read_only=True)

    class Meta:
        model = FieldAnalysis
        fields = (
            "field_id",
            "osm_id",
            "name",
            "landuse",
            "area_ha",
            "road_id",
            "road_name",
            "highway",
            "road_distance_m",
            "water_distance_m",
            "water_buffer_area_ha",
            "water_buffer_percent",
            "is_suitable",
        )

    def to_representation(self, instance):
        properties = super().to_representation(instance)

        return {
            "type": "Feature",
            "id": instance.field_id,
            "geometry": json.loads(instance.geom.geojson),
            "properties": properties,
        }