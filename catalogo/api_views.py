from rest_framework import generics

from .models import Producto
from .serializers import ProductoSerializer


class ProductoLista(generics.ListCreateAPIView):
    # GET /api/productos/ -> listado completo de productos (200)
    # POST /api/productos/ -> crea un producto (201) o 400 si los datos no son válidos
    queryset = Producto.objects.order_by("id")
    serializer_class = ProductoSerializer


class ProductoDetalle(generics.RetrieveUpdateDestroyAPIView):
    # GET /api/productos/<id>/ -> un producto (200) o 404 si no existe
    # PUT /api/productos/<id>/ -> reemplaza todos los datos (200) o 400
    # PATCH /api/productos/<id>/ -> cambia solo los campos enviados (200) o 400
    # DELETE /api/productos/<id>/ -> elimina el producto (204)
    queryset = Producto.objects.all()
    serializer_class = ProductoSerializer
