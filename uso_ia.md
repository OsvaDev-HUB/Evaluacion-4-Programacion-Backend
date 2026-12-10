# Uso de IA

Proyecto: Catálogo online Ferretería El Tornillo 
Evaluación: Sumativa 4, Unidad 3 · API RESTful con Django REST Framework y autenticación JWT.

Herramienta: Claude Code (modelo sonnet 5.5 en esfuerzo medio), usado como copiloto (nivel N2) desde la terminal.

## Parte 1: Registro de consultas

### 1. Análisis de la pauta, nuevo repositorio y configuración de DRF (etapa 0)

- **Prompt:** Analiza la pauta de la Evaluación Sumativa 4 ubicada en `docs/Evaluacion 4` y prepara el proyecto a partir de mi ES3, copia el código sin el entorno virtual, la base de datos ni el historial de Git, instala `djangorestframework` y `djangorestframework-simplejwt`, actualiza `requirements.txt`, configura `INSTALLED_APPS` y `REST_FRAMEWORK` según la documentación oficial y deja la base de datos poblada. Trabajaremos por etapas, con un máximo de 5 commits.
- **Respuesta:** resumió las etapas y la escala de apreciación. Copió el proyecto de la ES3 sin `.git`, `venv` ni `db.sqlite3`, creó el entorno virtual, instaló DRF 3.18.3 y simplejwt 5.5.1, actualizó `requirements.txt`, agregó `rest_framework` y `rest_framework_simplejwt` a `INSTALLED_APPS` y configuró `JWTAuthentication` en `REST_FRAMEWORK`. Migró y cargó los 40 productos con `loaddata`.
- **Qué usé o modifiqué:** usé el entorno y la configuración. Le indiqué que los commits, el remoto y los push los haría yo, así que el commit de la etapa 0 y la conexión con GitHub los hice personalmente.

### 2. Serializer y endpoints de lectura (etapa 1)

- **Prompt:** Comenzaremos con la implementacion de la etapa 1, crea un `ModelSerializer` del modelo `Producto` con las mismas validaciones del formulario de la tienda, y los endpoints `GET /api/productos/` (listado completo) y `GET /api/productos/<id>/` (detalle), respondiendo JSON con 200 y 404.
- **Respuesta:** creó `ProductoSerializer` en `catalogo/serializers.py` con validaciones de nombre (mínimo 3 caracteres), categoría no vacía, precio mayor a $0 y descripción obligatoria. Hizo las vistas con `ListAPIView` y `RetrieveAPIView` en `catalogo/api_views.py`, las rutas en `catalogo/api_urls.py` y las incluyó bajo `/api/` en `config/urls.py`. Probó el listado (200 con 40 productos), el detalle (200) y un id inexistente (404).
- **Qué usé o modifiqué:** usé el serializer y las vistas genéricas porque dejan el código corto y fácil de explicar. Revisé que las validaciones fueran las mismas del `ProductoForm` de la ES3.

### 3. Endpoints de escritura (etapa 2)

- **Prompt:** Ahora implementaremos la etapa 2 `POST`, `PUT`, `PATCH` y `DELETE` sobre el recurso productos, rechazando los datos inválidos con 400, y prueba cada operación sin dejar cambios en la base de datos.
- **Respuesta:** cambió las vistas a `ListCreateAPIView` y `RetrieveUpdateDestroyAPIView`. Probó dentro de una transacción que se deshace al final: POST válido 201, POST inválido 400 con un error por campo, PUT 200, PATCH 200, PATCH inválido 400, DELETE 204 y DELETE de un id inexistente 404. Advirtió que la escritura quedaba abierta sin token hasta la etapa 3.
- **Qué usé o modifiqué:** usé los cambios tal cual. Comprobé que la base de datos siguiera con sus 40 productos después de las pruebas.

### 4. Autenticación JWT y recomendaciones de seguridad (etapa 3)

- **Prompt:** Ahora en la etapa 3, configura simplejwt con los endpoints `POST /api/token/` y `POST /api/token/refresh/`, protege la escritura para que sin token responda 401 y la lectura siga pública. Entrega recomendaciones de seguridad para la implementación (expiración y refresco de tokens, permisos por método y manejo de errores), valídalas contra la documentación oficial de simplejwt y aplica las que correspondan. Verifica el flujo completo con el superusuario.
- **Respuesta:** revisó la documentación oficial de simplejwt 5.5.1 y notó que el login del proyecto usa backends propios (`usuarios.json`), por lo que un cliente registrado también puede obtener token. Entregó estas recomendaciones:
  1. Access token de corta duración y refresh de 1 día.
  2. Rotar el refresh y mandar el usado a la lista negra (`ROTATE_REFRESH_TOKENS`, `BLACKLIST_AFTER_ROTATION` y la app `token_blacklist`, que según la documentación requiere `migrate`).
  3. Permisos por método: lectura pública y escritura solo para administradores. `IsAuthenticatedOrReadOnly` no bastaba, porque cualquier cliente registrado podría modificar el catálogo.
  4. Poner `JWTAuthentication` primero para que una petición sin token reciba 401 con el encabezado `WWW-Authenticate: Bearer` y no 403.
  5. En producción, leer `SECRET_KEY` desde una variable de entorno, usar `DEBUG = False` y HTTPS, porque los tokens se firman con la `SECRET_KEY`.
- **Verificación:** token con contraseña mala 401, token del superusuario 200, POST/PATCH/DELETE con token 201/200/204, POST sin token 401, token falso 401, refresh 200, refresh reutilizado 401 por la lista negra y POST con token de cliente 403.
- **Qué usé o modifiqué:** apliqué las recomendaciones 1 a 4. En la 1 dejé el access en 15 minutos en vez de los 5 que trae por defecto simplejwt, para alcanzar a probar con calma. Para la 3 se creó el permiso propio `LecturaPublicaEscrituraAdmin` en `catalogo/permissions.py`. La recomendación 5 la revisé y no la apliqué, porque la evaluación se ejecuta en local; queda anotada como mejora para un despliegue real.

### 5. Prompt y generación de la colección de pruebas (etapa 4)

Le pedí a la IA que me ayudara a formular un prompt de nivel experto para la colección. Lo revisé, lo aprobé y lo envié así:

```
Actúa como un QA especializado en APIs REST. Genera una colección de Postman
(formato v2.1, JSON) para probar mi API hecha con Django REST Framework y
autenticación JWT con simplejwt.

Contexto de la API:
- Base URL: {{baseUrl}} = http://localhost:8000/api
- Recurso: /productos/ (listado y creación) y /productos/{id}/ (detalle,
  PUT, PATCH y DELETE). Campos: nombre (mín. 3 caracteres), categoria
  (no vacía), precio (entero mayor a 0), stock (entero >= 0) y descripcion
  (obligatoria).
- Token: POST /token/ con username y password devuelve access y refresh.
  POST /token/refresh/ devuelve un access nuevo y un refresh nuevo, porque
  la rotación está activa y el refresh usado queda en la lista negra.
- Permisos: la lectura es pública y la escritura es solo para
  administradores. Sin token o con un token inválido responde 401; con el
  token de un usuario que no es administrador responde 403.

Organiza la colección en carpetas, en este orden de ejecución:
1. Autenticación: token con el superusuario (200, guarda access y refresh
   en variables), token con contraseña incorrecta (401), refresh válido
   (200), y reutilizar el refresh anterior (401 por la lista negra).
2. Lectura pública: listado (200 y que sea un array), detalle existente
   (200) y detalle inexistente (404).
3. Escritura sin permisos: POST sin token (401), POST con token falso (401)
   y POST con el token del usuario cliente (403).
4. CRUD autenticado: POST válido (201, guarda el id creado en una variable),
   POST inválido (400, que la respuesta traiga errores por campo), PUT
   completo (200), PATCH parcial (200), PATCH con precio negativo (400),
   DELETE (204), GET del producto eliminado (404) y DELETE de un id
   inexistente (404).

Requisitos:
- Cada request debe tener un script de tests que valide el código esperado
  y, cuando corresponda, campos clave del JSON.
- Usa variables de colección (baseUrl, adminUser, adminPass, clienteUser,
  clientePass, access, refresh, refreshViejo, productoId) y no escribas
  contraseñas reales dentro de la colección.
- Encadena los requests con variables, para que la colección corra completa
  y en orden con Postman CLI (postman collection run).
- Pon en la descripción de cada request el código HTTP esperado y por qué.
- Además, entrega la misma batería como comandos curl, indicando el código
  esperado en cada caso.
```

- **Respuesta:** generó `pruebas/coleccion_api_productos.postman_collection.json` (19 requests y 35 aserciones en 4 carpetas) y `pruebas/pruebas_curl.sh`, que muestra el código esperado y el obtenido. Las ejecutó contra el servidor usando una copia de la base de datos y un superusuario temporal, para no modificar mi `db.sqlite3`.
- **Pruebas que fallaron inicialmente:** en la primera ejecución con Postman CLI fallaron **29 de 35 aserciones**. El log del servidor mostraba `RuntimeError ... APPEND_SLASH`: la colección generada armaba las URLs por partes y Postman las enviaba sin la barra final (`/api/token` en vez de `/api/token/`). Django no puede redirigir un POST a la URL con barra y respondía 500. Como no se obtuvo el token ni se creó el producto, el PUT, PATCH y DELETE fallaron en cadena. Solo pasaron los GET, porque Django sí redirige un GET.
- **Corrección aplicada:** el error estaba en la prueba, no en la API. Se cambió cada request para usar la URL completa como texto con la barra final (`{{baseUrl}}/token/`, `{{baseUrl}}/productos/{{productoId}}/`). En la segunda ejecución pasaron **35 de 35 aserciones** y el script curl dio 19 de 19.
- **Qué usé o modifiqué:** usé la colección corregida y el script curl. Los resultados de las dos ejecuciones quedaron en `pruebas_api.md` con lo esperado contra lo obtenido.

### 6. Ejecución en la app de Postman con capturas (etapa 4)

- **Prompt:** Sube la colección a mi cuenta de Postman usando el servidor MCP de Postman, ejecútala desde la app de escritorio contra el servidor local, saca capturas de los resultados y agrégalas a `pruebas_api.md`.
- **Respuesta:** subió la colección y un entorno "Local ES4" con el MCP de Postman, con las contraseñas como variables secretas vacías. Explicó que la ejecución en la nube de Postman no llega a `localhost` y que no podía controlar la app ni sacar capturas en mi escritorio, así que me indicó los pasos del Collection Runner. Mi workspace principal estaba en modo local (enlazado a la carpeta del proyecto) y no mostraba lo subido, por lo que creó la colección y el entorno en el workspace "test".
- **Qué usé o modifiqué:** completé las variables, ejecuté el Runner yo mismo y saqué las capturas: 19 requests, 35 de 35 tests aprobados y 0 errores. La IA copió las capturas a `pruebas/capturas/` y agregó la tercera ejecución a `pruebas_api.md`. Postman creó las carpetas `.postman/` y `postman/` en el proyecto, que se agregaron al `.gitignore`.


### 7. Corrección del test, tests de la API y README

- **Prompt:** Corrige el test de la fecha, agrega `.postman/` y `postman/` al `.gitignore`, crea pruebas automáticas de la API con `APITestCase` (401, 403, 201, 400, 404, refresco y lista negra) y actualiza el README con la documentación de la API.
- **Respuesta:** el test compara ahora con `timezone.localtime(pedido.fecha)`. Agregó la clase `ApiProductosTests` con 9 pruebas (listado, detalle, escritura sin token, token falso, credenciales malas, CRUD completo, datos inválidos, cliente con 403 y rotación del refresh). En el README agregó la tabla de endpoints, el flujo JWT con curl y cómo correr las pruebas. Comprobó que la cuenta `admin` de la tienda también puede escribir con su token, como dice el README.
- **Qué usé o modifiqué:** usé los cambios. La suite completa pasó con 75 tests (66 de la tienda y 9 de la API).


## Parte 2: Explicación del proceso

Para esta evaluación retomé el catálogo de la ferretería que ya tenía armado y usé Claude Code como apoyo para agregarle una API. Le pedí que me ayudara a interpretar la pauta y a configurar Django REST Framework y Simple JWT. La configuración que me propuso me sirvió tal como estaba.

Con esa base, armé la API para que se pudiera consultar el catálogo y también agregar, editar o eliminar productos. Aproveché las vistas que me sugirió la IA y revisé que se mantuvieran las mismas validaciones del formulario de la tienda. Para probar los cambios usé datos temporales y comprobé que al final siguieran estando los 40 productos originales.

La parte de seguridad me hizo revisar qué podía hacer cada usuario. Comparé las sugerencias de la IA con la documentación de Simple JWT y dejé que cualquiera pudiera consultar el catálogo, mientras que solo los administradores podían modificarlo. También configuré la renovación de los tokens para que el token de refresco anterior quedara invalidado después de usarlo.

Lo que más tuve que ajustar fue la colección de pruebas. En la primera ejecución fallaron 29 de las 35 comprobaciones porque a las URLs les faltaba la barra final. Como la solicitud del token fallaba, varias pruebas que dependían de él también fallaban. Después de corregir las rutas, pasaron todas las comprobaciones de Postman y las 19 pruebas con curl. Volví a ejecutar la colección desde la aplicación de escritorio y tomé las capturas para dejar evidencia.
