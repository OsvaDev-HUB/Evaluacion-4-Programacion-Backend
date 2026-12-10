from django.urls import path

from . import api_views

# Rutas de la API REST, se incluyen bajo /api/ en config/urls.py
urlpatterns = [
    path("productos/", api_views.ProductoLista.as_view(), name="api_productos"),
    path("productos/<int:pk>/", api_views.ProductoDetalle.as_view(), name="api_producto_detalle"),
]
