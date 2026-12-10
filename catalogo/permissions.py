from rest_framework.permissions import SAFE_METHODS, BasePermission


class LecturaPublicaEscrituraAdmin(BasePermission):
    # GET, HEAD y OPTIONS los puede usar cualquiera.
    # POST, PUT, PATCH y DELETE solo un usuario autenticado que sea administrador:
    # sin token responde 401 y con token de un cliente responde 403.
    message = "Solo un administrador puede modificar el catálogo."

    def has_permission(self, request, view):
        if request.method in SAFE_METHODS:
            return True
        return bool(request.user and request.user.is_authenticated and request.user.is_staff)
