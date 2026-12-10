from rest_framework import serializers

from .models import Producto


class ProductoSerializer(serializers.ModelSerializer):
    # Convierte un Producto a JSON y valida los datos que llegan a la API

    class Meta:
        model = Producto
        fields = ["id", "nombre", "categoria", "precio", "stock", "descripcion"]
        read_only_fields = ["id"]
        # En el modelo la descripción es opcional, pero en la tienda se pide siempre
        extra_kwargs = {"descripcion": {"required": True, "allow_blank": False}}

    def validate_nombre(self, valor):
        valor = valor.strip()
        if len(valor) < 3:
            raise serializers.ValidationError("El nombre debe tener al menos 3 caracteres.")
        return valor

    def validate_categoria(self, valor):
        valor = valor.strip()
        if not valor:
            raise serializers.ValidationError("La categoría no puede quedar vacía.")
        return valor

    def validate_precio(self, valor):
        if valor < 1:
            raise serializers.ValidationError("El precio debe ser mayor a $0.")
        return valor
