# StreamFlix

Catálogo de películas y series con recomendaciones. Hecho con JSP, Weka (J48) y SQL Server en Somee, y desplegado en Render.

## Funciones

- Registro e inicio de sesión (las contraseñas se guardan cifradas).
- Catálogo con portadas.
- Botón "Me interesa" y recomendaciones de contenido parecido.
- Detalle de cada título con similares y árbol J48.

## Estructura

- `src/main/webapp/`
  - `login.jsp`, `logout.jsp`: acceso y registro.
  - `peliculas.jsp`: catálogo y recomendaciones.
  - `similares.jsp`: detalle, similares y J48.
  - `interesa.jsp`: guarda o quita "Me interesa".
  - `portadas.jsp`: carga las portadas que faltan desde TMDB.
  - `conexion.jsp`, `estilo.css`, `index.jsp`: conexión, estilos e inicio.
- `pom.xml`: dependencias (Weka y driver de SQL Server) y empaquetado en `ROOT.war`.
- `Dockerfile`: compila con Maven y ejecuta en Tomcat 10.1.

## Variables de entorno (Render > Environment)

| Variable | Valor |
|---|---|
| `DB_SERVIDOR` | servidor de Somee (`xxx.mssql.somee.com`) |
| `DB_BASE` | nombre de la base de datos |
| `DB_USUARIO` | usuario de Somee |
| `DB_CLAVE` | clave de Somee |
| `TMDB_API_KEY` | clave de la API de TMDB (para las portadas) |
| `PORT` | `8080` |

## Despliegue

1. Sube el proyecto a un repositorio de GitHub.
2. En Render: **New > Web Service** y conecta el repositorio.
3. Elige **Docker** y el plan **Free**.
4. Agrega las variables de entorno y crea el servicio.

La base de datos debe tener las tablas del catálogo. La aplicación crea `Cuentas` y `MeInteresa` por sí sola.

Para cargar las portadas, inicia sesión y abre `/portadas.jsp`.

---

This product uses the TMDB API but is not endorsed or certified by TMDB.
