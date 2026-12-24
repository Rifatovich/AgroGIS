from django.shortcuts import get_object_or_404
from rest_framework.decorators import api_view
from rest_framework.response import Response

from .models import FieldAnalysis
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