# Pruebas de la API REST de productos

Pruebas de la API del catálogo de El Tornillo (ES4). La colección se generó con IA (ver `uso_ia.md`) y se ejecutó contra el servidor local.

## Archivos

- `pruebas/coleccion_api_productos.postman_collection.json`: colección de Postman (v2.1) con 19 requests y 35 aserciones, organizada en 4 carpetas que se ejecutan en orden.
- `pruebas/pruebas_curl.sh`: las mismas 19 pruebas con curl; muestra el código esperado y el obtenido en cada una.

## Cómo ejecutarlas

Con el servidor levantado (`python manage.py runserver`), un superusuario creado con `createsuperuser` y el usuario `cliente` de `data/usuarios.json`. Las contraseñas no están en la colección, se pasan al ejecutar:

```bash
# Postman CLI
postman collection run pruebas/coleccion_api_productos.postman_collection.json \
  --env-var "adminUser=TU_SUPERUSUARIO" --env-var "adminPass=TU_CLAVE" \
  --env-var "clientePass=CLAVE_DEL_CLIENTE"

# curl
ADMIN_USER=TU_SUPERUSUARIO ADMIN_PASS='TU_CLAVE' CLIENTE_PASS='CLAVE_DEL_CLIENTE' bash pruebas/pruebas_curl.sh
```

En Postman (app de escritorio) se importa el JSON y se completan las variables `adminUser`, `adminPass` y `clientePass` en la pestaña Variables de la colección.

## Primera ejecución (con falla)

Fecha: 09-12-2026, Postman CLI 1.94.0.

Resultado: **29 de 35 aserciones fallaron**. Solo pasaron las 3 pruebas GET (listado, detalle y 404).

| Prueba | Esperado | Obtenido |
|---|---|---|
| Token con el superusuario | 200 | 500 |
| Token con contraseña incorrecta | 401 | 500 |
| Refresh válido | 200 | 500 |
| Reutilizar el refresh anterior | 401 | 500 |
| Listado de productos | 200 | 200 |
| Detalle existente | 200 | 200 |
| Detalle inexistente | 404 | 404 |
| POST sin token | 401 | 500 |
| POST con token falso | 401 | 500 |
| Token del usuario cliente | 200 | 500 |
| POST con token de cliente | 403 | 500 |
| POST válido | 201 | 500 |
| POST inválido | 400 | 500 |
| PUT completo | 200 | 401 |
| PATCH parcial | 200 | 401 |
| PATCH con precio negativo | 400 | 401 |
| DELETE | 204 | 401 |
| GET del producto eliminado | 404 | 200 |
| DELETE inexistente | 404 | 500 |

**Causa:** el error estaba en la colección, no en la API. En el log del servidor aparecía `RuntimeError: You called this URL via POST, but the URL doesn't end in a slash and you have APPEND_SLASH set`. La colección generada armaba las URLs como lista de partes (`path`) y Postman las enviaba sin el `/` final (`/api/token` en vez de `/api/token/`). Django puede redirigir un GET a la URL con barra, por eso los GET pasaron, pero no puede hacerlo con un POST sin perder los datos y responde 500.

El resto fue efecto en cadena: como no se obtuvo el token ni se creó el producto, las variables `access` y `productoId` quedaron vacías y el PUT, PATCH y DELETE se enviaron a `/api/productos/` sin token válido (401), y el "GET del producto eliminado" terminó pidiendo el listado (200).

**Corrección:** se cambió la prueba, no la API. Cada request ahora usa la URL completa como texto (`{{baseUrl}}/token/`, `{{baseUrl}}/productos/{{productoId}}/`), con la barra final que exige Django.

## Segunda ejecución (después de corregir)

Fecha: 09-12-2026. Resultado: **19 requests, 35 de 35 aserciones correctas**. El script curl dio el mismo resultado (19 correctas, 0 con falla).

| # | Carpeta | Prueba | Método y ruta | Esperado | Obtenido | Resultado |
|---|---|---|---|---|---|---|
| 1 | Autenticación | Token con el superusuario | POST /api/token/ | 200 | 200 | OK |
| 2 | Autenticación | Token con contraseña incorrecta | POST /api/token/ | 401 | 401 | OK |
| 3 | Autenticación | Refresh válido (entrega un refresh nuevo) | POST /api/token/refresh/ | 200 | 200 | OK |
| 4 | Autenticación | Reutilizar el refresh anterior (lista negra) | POST /api/token/refresh/ | 401 | 401 | OK |
| 5 | Lectura pública | Listado de productos | GET /api/productos/ | 200 | 200 | OK |
| 6 | Lectura pública | Detalle existente | GET /api/productos/1/ | 200 | 200 | OK |
| 7 | Lectura pública | Detalle inexistente | GET /api/productos/99999/ | 404 | 404 | OK |
| 8 | Sin permisos | POST sin token | POST /api/productos/ | 401 | 401 | OK |
| 9 | Sin permisos | POST con token falso | POST /api/productos/ | 401 | 401 | OK |
| 10 | Sin permisos | Token del usuario cliente | POST /api/token/ | 200 | 200 | OK |
| 11 | Sin permisos | POST con token de cliente (no es admin) | POST /api/productos/ | 403 | 403 | OK |
| 12 | CRUD | POST válido | POST /api/productos/ | 201 | 201 | OK |
| 13 | CRUD | POST inválido (errores por campo) | POST /api/productos/ | 400 | 400 | OK |
| 14 | CRUD | PUT completo | PUT /api/productos/41/ | 200 | 200 | OK |
| 15 | CRUD | PATCH parcial (solo stock) | PATCH /api/productos/41/ | 200 | 200 | OK |
| 16 | CRUD | PATCH con precio negativo | PATCH /api/productos/41/ | 400 | 400 | OK |
| 17 | CRUD | DELETE | DELETE /api/productos/41/ | 204 | 204 | OK |
| 18 | CRUD | GET del producto eliminado | GET /api/productos/41/ | 404 | 404 | OK |
| 19 | CRUD | DELETE inexistente | DELETE /api/productos/99999/ | 404 | 404 | OK |

Además del código, la colección revisa el contenido de las respuestas: que el listado sea JSON con los campos del producto, que el refresh nuevo sea distinto al anterior, que el 401 traiga el encabezado `WWW-Authenticate: Bearer`, que el 400 traiga un error por cada campo inválido y que el PATCH cambie solo el stock.

## Tercera ejecución: app de escritorio de Postman (Collection Runner)

Fecha: 09-12-2026, 21:42. La colección y el entorno "Local ES4" se subieron a Postman con el MCP de Postman y se ejecutaron desde el Collection Runner de la app de escritorio contra el servidor local.

Resultado: **19 requests, 35 de 35 tests aprobados, 0 fallidos, 0 errores** (duración 2,5 s, respuesta promedio 96 ms). Coincide con lo obtenido en Postman CLI y curl.

**Orden de ejecución en el Runner** (19 de 19 requests seleccionados):

![Runner con los 19 requests](pruebas/capturas/01-runner-19-requests.png)

**Autenticación y lectura**: token del superusuario (200), contraseña incorrecta (401), refresh válido (200) y refresh reutilizado rechazado por la lista negra (401):

![Resultados de autenticación](pruebas/capturas/02-resultados-autenticacion.png)

**Lectura y escritura sin permisos**: detalle inexistente (404), POST sin token (401), token falso (401), token del cliente (200) y POST con token de cliente (403):

![Resultados de lectura y permisos](pruebas/capturas/03-resultados-lectura-y-permisos.png)

**CRUD autenticado**: POST válido (201), POST inválido (400), PUT (200) y PATCH (200). A la derecha, la respuesta del PATCH: el stock cambió a 3 y el precio se mantuvo en 9490:

![Resultados del CRUD](pruebas/capturas/04-resultados-crud.png)

**Fin del CRUD**: PATCH con precio negativo (400), DELETE (204), GET del producto eliminado (404) y DELETE inexistente (404):

![Resultados finales del CRUD](pruebas/capturas/05-resultados-crud-final.png)
