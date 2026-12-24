
import json

from django.shortcuts import get_object_or_404
from rest_framework.decorators import api_view
from rest_framework.response import Response

from .models import (
    District,
    Road,
    Waterway,
    WaterBody,
    FieldAnalysis,
    WaterBuffer,
)
from .serializers import FieldAnalysisSerializer


@api_view(["GET"])
def field_list(request):
    fields = FieldAnalysis.objects.all().order_by("field_id")
    serializer = FieldAnalysisSerializer(fields, many=True)

    return Response({
        "type": "FeatureCollection",
        "features": serializer.data,
    })


@api_view(["GET"])
def field_detail(request, field_id):
    field = get_object_or_404(
        FieldAnalysis,
        field_id=field_id,
    )

    serializer = FieldAnalysisSerializer(field)

    return Response(serializer.data)


def build_feature_collection(queryset, property_fields):
    features = []

    for obj in queryset.iterator():
        features.append({
            "type": "Feature",
            "id": obj.pk,
            "geometry": json.loads(obj.geom.geojson),
            "properties": {
                field: getattr(obj, field)
                for field in property_fields
            },
        })

    return Response({
        "type": "FeatureCollection",
        "features": features,
    })


@api_view(["GET"])
def district_list(request):
    return build_feature_collection(
        District.objects.all(),
        ("id", "osm_id", "name"),
    )


@api_view(["GET"])
def road_list(request):
    return build_feature_collection(
        Road.objects.all(),
        ("id", "name", "highway", "surface", "maxspeed"),
    )


@api_view(["GET"])
def waterway_list(request):
    return build_feature_collection(
        Waterway.objects.all(),
        ("id", "name", "waterway"),
    )


@api_view(["GET"])
def water_body_list(request):
    return build_feature_collection(
        WaterBody.objects.all(),
        ("id", "name", "water_type"),
    )

@api_view(["GET"])
def water_buffer_list(request):
    return build_feature_collection(
        WaterBuffer.objects.all(),
        ("id", "buffer_distance_m"),
    )
