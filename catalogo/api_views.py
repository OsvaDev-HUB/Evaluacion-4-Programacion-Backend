from rest_framework import generics

from .models import Producto
from .serializers import ProductoSerializer


class ProductoLista(generics.ListAPIView):
    # GET /api/productos/ -> listado completo de productos (200)
    queryset = Producto.objects.order_by("id")
    serializer_class = ProductoSerializer


class ProductoDetalle(generics.RetrieveAPIView):
    # GET /api/productos/<id>/ -> un producto (200) o 404 si no existe
    queryset = Producto.objects.all()
    serializer_class = ProductoSerializer
