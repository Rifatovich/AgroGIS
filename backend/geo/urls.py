from django.urls import path

from . import views


urlpatterns = [
    path("fields/", views.field_list, name="field-list"),
    path(
        "fields/<int:field_id>/",
        views.field_detail,
        name="field-detail",
    ),
]