from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

from . import api_views

# Rutas de la API REST, se incluyen bajo /api/ en config/urls.py
urlpatterns = [
    path("productos/", api_views.ProductoLista.as_view(), name="api_productos"),
    path("productos/<int:pk>/", api_views.ProductoDetalle.as_view(), name="api_producto_detalle"),
    # Obtener el par de tokens (access y refresh) con usuario y contraseña
    path("token/", TokenObtainPairView.as_view(), name="token_obtain_pair"),
    # Pedir un access nuevo usando el refresh
    path("token/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
]
