<p align="center">
  <img src="catalogo/static/catalogo/img/marca/logo.webp" alt="Logo Ferretería El Tornillo" width="140">
</p>

<h1 align="center">Ferretería El Tornillo</h1>

<p align="center">
  API REST del catálogo con Django REST Framework y autenticación JWT<br>
  Evaluación Sumativa 4 · Programación Back End (TI3041)
</p>

---

Proyecto desarrollado con Django para la Evaluación Sumativa 4 de Programación Back End. Corresponde a la variante A de la pauta: un catálogo online para una ferretería con 40 productos (nombre, categoría, precio y stock).

El proyecto parte del código de la Evaluación Sumativa 3 (tienda, CRUD web, reportes y clientes). En esta evaluación el negocio expone su catálogo como una **API REST** para integrarlo con otras aplicaciones: la lectura es pública, la escritura está protegida con **JWT** y todo responde en JSON.

## Novedades de la ES4 por etapa

### Etapa 0: DRF

- Repositorio nuevo con el proyecto de la ES3 funcionando y los 40 productos cargados desde la fixture.
- Instalación de `djangorestframework` y `djangorestframework-simplejwt`, agregados a `requirements.txt`, a `INSTALLED_APPS` y al bloque `REST_FRAMEWORK` de `settings.py`.

### Etapa 1: lectura

- `ProductoSerializer` (`catalogo/serializers.py`), un `ModelSerializer` con validaciones: nombre de al menos 3 caracteres, categoría no vacía, precio mayor a $0, stock no negativo y descripción obligatoria.
- `GET /api/productos/` (listado completo) y `GET /api/productos/<id>/` (detalle), con 200 o 404.

### Etapa 2: escritura

- `POST`, `PUT`, `PATCH` y `DELETE` con las vistas genéricas de DRF (`ListCreateAPIView` y `RetrieveUpdateDestroyAPIView`).
- Los datos inválidos se rechazan con 400 y un mensaje por cada campo.

### Etapa 3: JWT

- `POST /api/token/` entrega el par de tokens (access y refresh) y `POST /api/token/refresh/` los renueva.
- Permiso propio `LecturaPublicaEscrituraAdmin` (`catalogo/permissions.py`): leer es público; escribir exige un token de un administrador. Sin token responde 401 y con el token de un cliente responde 403.
- Recomendaciones de seguridad aplicadas (detalle en `uso_ia.md`): access de 15 minutos, refresh de 1 día, rotación del refresh con lista negra (`token_blacklist`) y JWT como primera autenticación para que la falta de token responda 401.

### Etapa 4: pruebas y entrega

- Colección de pruebas generada con IA: 19 requests en Postman (`pruebas/coleccion_api_productos.postman_collection.json`) y la misma batería en curl (`pruebas/pruebas_curl.sh`).
- Resultados reales (esperado vs obtenido, incluida la falla inicial y su corrección) y capturas de Postman en `pruebas_api.md`.
- Pruebas automáticas de la API en `catalogo/tests.py` (`ApiProductosTests`).
- Documento de uso de IA (`uso_ia.md`) en la raíz del repositorio.

## Instalación

Se necesita Python 3 y `pip`.

En Linux o macOS:

```bash
python3 -m venv venv
source venv/bin/activate
python -m pip install -r requirements.txt
python manage.py migrate
python manage.py loaddata productos
python manage.py createsuperuser
python manage.py runserver
```

En Windows:

```bash
py -m venv venv
venv\Scripts\activate
python -m pip install -r requirements.txt
python manage.py migrate
python manage.py loaddata productos
python manage.py createsuperuser
python manage.py runserver
```

Luego se puede abrir la tienda en <http://127.0.0.1:8000/> y el administrador de Django en <http://127.0.0.1:8000/admin/>.

El comando `loaddata productos` carga los 40 productos de la fixture en la base de datos. La base de datos (`db.sqlite3`) no se sube al repositorio, por eso hay que crear el superusuario con `createsuperuser` después de clonar. En un clon nuevo no hay pedidos ni consultas: aparecen al comprar o al enviar una consulta desde el sitio.

## Credenciales de prueba

| Tipo de cuenta | Usuario | Contraseña | Dónde ingresa |
| --- | --- | --- | --- |
| Superusuario (Django Admin) | `superadmin` | `SuperAdminTornillo2026!` | <http://127.0.0.1:8000/admin/> |
| Administrador de la tienda | `admin` | `AdminTornillo2026!` | <http://127.0.0.1:8000/cuenta/ingresar/> |
| Cliente | `cliente` | `ClienteTornillo2026!` | <http://127.0.0.1:8000/cuenta/ingresar/> |

Las cuentas de la tienda (`admin` y `cliente`) vienen de la ES1 y están guardadas en `data/usuarios.json`. El superusuario se crea con `createsuperuser` usando esos datos.

En la API, el superusuario y la cuenta `admin` pueden escribir; la cuenta `cliente` puede obtener un token, pero solo leer (recibe 403 al intentar escribir).

## API REST

Base: `http://127.0.0.1:8000/api/`

| Método | Ruta | Acceso | Respuesta |
| --- | --- | --- | --- |
| `POST` | `/api/token/` | Público | 200 con `access` y `refresh`, o 401 con credenciales malas |
| `POST` | `/api/token/refresh/` | Público | 200 con un `access` y un `refresh` nuevos, o 401 si el refresh no es válido |
| `GET` | `/api/productos/` | Público | 200 con el listado completo |
| `GET` | `/api/productos/<id>/` | Público | 200 con el producto, o 404 |
| `POST` | `/api/productos/` | Administrador con token | 201, o 400 con datos inválidos |
| `PUT` | `/api/productos/<id>/` | Administrador con token | 200, 400 o 404 |
| `PATCH` | `/api/productos/<id>/` | Administrador con token | 200, 400 o 404 |
| `DELETE` | `/api/productos/<id>/` | Administrador con token | 204 o 404 |

Sin token, cualquier escritura responde **401**; con el token de un cliente responde **403**.

Campos del producto: `id` (solo lectura), `nombre`, `categoria`, `precio`, `stock` y `descripcion`.

### Flujo con JWT

```bash
# 1. Obtener los tokens con el superusuario
curl -X POST http://127.0.0.1:8000/api/token/ \
  -H "Content-Type: application/json" \
  -d '{"username": "superadmin", "password": "SuperAdminTornillo2026!"}'

# 2. Crear un producto enviando el access en la cabecera Authorization
curl -X POST http://127.0.0.1:8000/api/productos/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <access>" \
  -d '{"nombre": "Llave inglesa 10 pulgadas", "categoria": "Herramientas manuales", "precio": 7990, "stock": 12, "descripcion": "Llave ajustable de acero cromado."}'

# 3. Cuando el access vence (15 minutos), pedir uno nuevo con el refresh
curl -X POST http://127.0.0.1:8000/api/token/refresh/ \
  -H "Content-Type: application/json" \
  -d '{"refresh": "<refresh>"}'
```

El refresh rota: cada refresco entrega uno nuevo y el anterior queda en la lista negra, así que no se puede volver a usar.

### Pruebas de la API

Con el servidor levantado y el superusuario creado:

```bash
# Colección de Postman con Postman CLI
postman collection run pruebas/coleccion_api_productos.postman_collection.json \
  --env-var "adminUser=superadmin" --env-var "adminPass=SuperAdminTornillo2026!" \
  --env-var "clientePass=ClienteTornillo2026!"

# La misma batería con curl
ADMIN_USER=superadmin ADMIN_PASS='SuperAdminTornillo2026!' CLIENTE_PASS='ClienteTornillo2026!' bash pruebas/pruebas_curl.sh
```

La colección también se puede importar en la app de Postman (completando las variables `adminUser`, `adminPass` y `clientePass`). Los resultados obtenidos están en `pruebas_api.md`.

## Rutas del sitio web (desde la ES3)

Tienda y clientes:

- `/`: portada de la ferretería.
- `/catalogo/`: catálogo de productos leído desde la base de datos.
- `/producto/<id>/`: detalle de un producto (guarda el producto en «vistos recientemente»).
- `/carrito/` y `/compra/`: carrito y confirmación del pedido.
- `/pedido/<código>/`: detalle y rastreo de un pedido.
- `/consultas/`: formulario de consultas de clientes.
- `/cuenta/`: «Mi cuenta» con pedidos, consultas, datos, ofertas y vistos recientemente.
- `/cuenta/mis-datos/`: datos del cliente (bloqueados hasta presionar «Editar mis datos»).
- `/cuenta/ingresar/` y `/cuenta/registro/`: ingreso y registro.

Administración de la tienda (cuenta `admin`, desde el menú «Mi cuenta»):

- `/gestion/`: CRUD de productos y ajuste de stock.
- `/gestion/pedidos/`: pedidos con filtro y cambio de estado.
- `/gestion/consultas/`: bandeja de consultas para responder.
- `/gestion/reportes/categorias/`: reporte 1, resumen por categoría.
- `/gestion/reportes/stock-critico/`: reporte 2, stock crítico.
- `/gestion/reportes/ventas/`: reporte de ventas.
- `/gestion/suscriptores/`: suscriptores a las ofertas.
- `/admin/`: Django Admin con todos los modelos registrados.

## Archivos principales

- `catalogo/models.py`: modelos `Producto`, `Pedido`, `DetallePedido`, `ConsultaCliente`, `PerfilCliente` y `Suscripcion`.
- `catalogo/forms.py`: formularios, entre ellos `ProductoForm` y `ConsultaForm` (`ModelForm`).
- `catalogo/views.py`: vistas, consultas del ORM de los reportes y uso de la sesión.
- `catalogo/excel.py`: arma los archivos Excel de los reportes (solo da formato; los datos vienen de la vista).
- `catalogo/admin.py`: configuración de los modelos en Django Admin.
- `catalogo/urls.py`: rutas de la tienda y de la gestión.
- `catalogo/serializers.py`: `ProductoSerializer` con las validaciones de la API.
- `catalogo/api_views.py`: vistas de la API (listado, creación, detalle, actualización y eliminación).
- `catalogo/api_urls.py`: rutas de la API y de los tokens JWT, incluidas bajo `/api/`.
- `catalogo/permissions.py`: permiso de lectura pública y escritura solo para administradores.
- `catalogo/migrations/`: migraciones de los modelos.
- `catalogo/fixtures/productos.json`: poblamiento inicial de 40 productos.
- `catalogo/backends.py` y `catalogo/usuarios.py`: login de la tienda con `data/usuarios.json`.
- `catalogo/tests.py`: pruebas automáticas del sitio y de la API.
- `catalogo/templates/`: templates del sitio.
- `catalogo/static/catalogo/`: estilos, JavaScript e imágenes.
- `config/settings.py`: configuración del proyecto, de la base de datos, de DRF y de simplejwt.
- `pruebas/`: colección de Postman, script curl y capturas de la ejecución en Postman.
- `pruebas_api.md`: resultados de las pruebas de la API (esperado vs obtenido).
- `uso_ia.md`: registro del uso de IA durante la evaluación.

## Comprobación

Con el entorno virtual activado:

```bash
python manage.py check
python manage.py test
```

Las compras son solo una demostración académica: no se realizan pagos, envíos ni correos reales.
