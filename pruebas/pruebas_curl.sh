#!/usr/bin/env bash
# Pruebas de la API de productos con curl (misma batería que la colección de Postman).
# Las contraseñas no se escriben aquí, se pasan como variables al ejecutar:
#   ADMIN_USER=tu_superusuario ADMIN_PASS='tu_clave' CLIENTE_PASS='clave_del_cliente' bash pruebas/pruebas_curl.sh

BASE="${BASE:-http://localhost:8000/api}"
ADMIN_USER="${ADMIN_USER:?Falta ADMIN_USER}"
ADMIN_PASS="${ADMIN_PASS:?Falta ADMIN_PASS}"
CLIENTE_USER="${CLIENTE_USER:-cliente}"
CLIENTE_PASS="${CLIENTE_PASS:?Falta CLIENTE_PASS}"

PRODUCTO='{"nombre": "Llave inglesa 10 pulgadas", "categoria": "Herramientas manuales", "precio": 7990, "stock": 12, "descripcion": "Llave ajustable de acero cromado con escala en milímetros."}'
PRODUCTO_PUT='{"nombre": "Llave inglesa 12 pulgadas", "categoria": "Herramientas manuales", "precio": 9490, "stock": 8, "descripcion": "Llave ajustable de acero cromado con escala en milímetros."}'
INVALIDO='{"nombre": "ab", "categoria": "", "precio": 0, "stock": -3}'

ok=0
fallas=0
CUERPO=/tmp/respuesta_api.json

# Saca un campo de texto o número del último JSON recibido
campo() {
    python3 -c "import json,sys; print(json.load(open('$CUERPO')).get('$1', ''))"
}

# prueba "nombre" codigo_esperado metodo ruta [json] [token]
prueba() {
    local nombre="$1" esperado="$2" metodo="$3" ruta="$4" datos="$5" token="$6"
    local opciones=(-s -o "$CUERPO" -w "%{http_code}" -X "$metodo" "$BASE$ruta")
    [ -n "$datos" ] && opciones+=(-H "Content-Type: application/json" -d "$datos")
    [ -n "$token" ] && opciones+=(-H "Authorization: Bearer $token")
    local obtenido
    obtenido=$(curl "${opciones[@]}")
    if [ "$obtenido" = "$esperado" ]; then
        ok=$((ok + 1)); echo "OK    | $nombre | esperado $esperado | obtenido $obtenido"
    else
        fallas=$((fallas + 1)); echo "FALLA | $nombre | esperado $esperado | obtenido $obtenido | $(cat "$CUERPO")"
    fi
}

echo "== 1. Autenticación"
prueba "Token con el superusuario" 200 POST /token/ "{\"username\": \"$ADMIN_USER\", \"password\": \"$ADMIN_PASS\"}"
ACCESS=$(campo access); REFRESH=$(campo refresh)
prueba "Token con contraseña incorrecta" 401 POST /token/ "{\"username\": \"$ADMIN_USER\", \"password\": \"clave-incorrecta\"}"
REFRESH_VIEJO="$REFRESH"
prueba "Refresh válido" 200 POST /token/refresh/ "{\"refresh\": \"$REFRESH_VIEJO\"}"
ACCESS=$(campo access); REFRESH=$(campo refresh)
prueba "Reutilizar el refresh anterior" 401 POST /token/refresh/ "{\"refresh\": \"$REFRESH_VIEJO\"}"

echo "== 2. Lectura pública"
prueba "Listado de productos" 200 GET /productos/
prueba "Detalle existente" 200 GET /productos/1/
prueba "Detalle inexistente" 404 GET /productos/99999/

echo "== 3. Escritura sin permisos"
prueba "POST sin token" 401 POST /productos/ "$PRODUCTO"
prueba "POST con token falso" 401 POST /productos/ "$PRODUCTO" "token.falso.123"
prueba "Token del usuario cliente" 200 POST /token/ "{\"username\": \"$CLIENTE_USER\", \"password\": \"$CLIENTE_PASS\"}"
ACCESS_CLIENTE=$(campo access)
prueba "POST con token de cliente" 403 POST /productos/ "$PRODUCTO" "$ACCESS_CLIENTE"

echo "== 4. CRUD autenticado"
prueba "POST válido" 201 POST /productos/ "$PRODUCTO" "$ACCESS"
ID=$(campo id)
prueba "POST inválido" 400 POST /productos/ "$INVALIDO" "$ACCESS"
prueba "PUT completo" 200 PUT "/productos/$ID/" "$PRODUCTO_PUT" "$ACCESS"
prueba "PATCH parcial" 200 PATCH "/productos/$ID/" '{"stock": 3}' "$ACCESS"
prueba "PATCH con precio negativo" 400 PATCH "/productos/$ID/" '{"precio": -500}' "$ACCESS"
prueba "DELETE" 204 DELETE "/productos/$ID/" "" "$ACCESS"
prueba "GET del producto eliminado" 404 GET "/productos/$ID/"
prueba "DELETE inexistente" 404 DELETE /productos/99999/ "" "$ACCESS"

echo "== Resultado: $ok correctas, $fallas con falla"
