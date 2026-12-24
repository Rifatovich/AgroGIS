from django.contrib.gis.db import models


class District(models.Model):
    id = models.BigAutoField(primary_key=True)
    osm_id = models.BigIntegerField(unique=True)
    name = models.TextField()
    geom = models.MultiPolygonField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."districts"'

    def __str__(self):
        return self.name


class AgriculturalField(models.Model):
    id = models.BigAutoField(primary_key=True)
    district = models.ForeignKey(
        District,
        on_delete=models.DO_NOTHING,
        db_column="district_id",
    )
    osm_id = models.BigIntegerField()
    osm_type = models.TextField()
    name = models.TextField(null=True, blank=True)
    landuse = models.TextField()
    geom = models.MultiPolygonField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."agricultural_fields"'
        unique_together = (("osm_type", "osm_id"),)

    def __str__(self):
        return self.name or f"Field {self.id}"


class Road(models.Model):
    id = models.BigAutoField(primary_key=True)
    district = models.ForeignKey(
        District,
        on_delete=models.DO_NOTHING,
        db_column="district_id",
    )
    osm_id = models.BigIntegerField()
    osm_type = models.TextField()
    name = models.TextField(null=True, blank=True)
    highway = models.TextField()
    surface = models.TextField(null=True, blank=True)
    maxspeed = models.TextField(null=True, blank=True)
    geom = models.MultiLineStringField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."roads"'
        unique_together = (("osm_type", "osm_id"),)

    def __str__(self):
        return self.name or f"Road {self.id}"


class Waterway(models.Model):
    id = models.BigAutoField(primary_key=True)
    district = models.ForeignKey(
        District,
        on_delete=models.DO_NOTHING,
        db_column="district_id",
    )
    osm_id = models.BigIntegerField()
    osm_type = models.TextField()
    name = models.TextField(null=True, blank=True)
    waterway = models.TextField(null=True, blank=True)
    geom = models.MultiLineStringField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."waterways"'
        unique_together = (("osm_type", "osm_id"),)

    def __str__(self):
        return self.name or f"Waterway {self.id}"


class WaterBody(models.Model):
    id = models.BigAutoField(primary_key=True)
    district = models.ForeignKey(
        District,
        on_delete=models.DO_NOTHING,
        db_column="district_id",
    )
    osm_id = models.BigIntegerField()
    osm_type = models.TextField()
    name = models.TextField(null=True, blank=True)
    water_type = models.TextField(null=True, blank=True)
    geom = models.MultiPolygonField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."water_bodies"'
        unique_together = (("osm_type", "osm_id"),)

    def __str__(self):
        return self.name or f"Water body {self.id}"

class FieldAnalysis(models.Model):
    field_id = models.BigIntegerField(primary_key=True)
    osm_id = models.BigIntegerField()
    name = models.TextField(null=True, blank=True)
    landuse = models.TextField()
    area_ha = models.FloatField()

    road_id = models.BigIntegerField(null=True)
    road_name = models.TextField(null=True, blank=True)
    highway = models.TextField(null=True, blank=True)
    road_distance_m = models.FloatField(null=True)

    water_distance_m = models.FloatField(null=True)
    water_buffer_area_ha = models.FloatField(null=True)
    water_buffer_percent = models.FloatField(null=True)

    geom = models.MultiPolygonField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."mv_field_analysis"'

    @property
    def is_suitable(self):
        return (
            self.area_ha >= 50
            and self.road_distance_m is not None
            and self.road_distance_m <= 500
            and self.water_distance_m is not None
            and self.water_distance_m <= 500
        )

    def __str__(self):
        return f"Field analysis {self.field_id}"

class WaterBuffer(models.Model):
    id = models.IntegerField(primary_key=True)
    buffer_distance_m = models.IntegerField()
    geom = models.MultiPolygonField(srid=4326)

    class Meta:
        managed = False
        db_table = '"agro"."v_water_buffer_100m"'

    def __str__(self):
        return f"Water buffer {self.buffer_distance_m} m"