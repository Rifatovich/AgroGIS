
from django.urls import path

from . import views


urlpatterns = [
    path("fields/", views.field_list, name="field-list"),
    path(
        "fields/<int:field_id>/",
        views.field_detail,
        name="field-detail",
    ),
    path(
        "districts/",
        views.district_list,
        name="district-list",
    ),
    path(
        "roads/",
        views.road_list,
        name="road-list",
    ),
    path(
        "waterways/",
        views.waterway_list,
        name="waterway-list",
    ),
    path(
        "water-bodies/",
        views.water_body_list,
        name="water-body-list",
    ),
        path(
        "water-buffer/",
        views.water_buffer_list,
        name="water-buffer-list",
    ),
]
