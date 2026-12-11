# StreamFlix (JSP + Weka J48 + SQL Server en Somee) - despliegue en Render

## Estructura
- `src/main/webapp/` -> paginas JSP (`peliculas.jsp`, `similares.jsp`, `conexion.jsp`)
- `pom.xml` -> descarga Weka y el driver de SQL Server y arma `ROOT.war`
- `Dockerfile` -> compila con Maven y lo ejecuta en Tomcat 10.1

## Variables de entorno (Render > Environment)
| Variable     | Valor                                   |
|--------------|-----------------------------------------|
| DB_SERVIDOR  | servidor de Somee (xxx.mssql.somee.com) |
| DB_BASE      | nombre de la base de datos              |
| DB_USUARIO   | usuario de Somee                        |
| DB_CLAVE     | clave de Somee                          |
| PORT         | 8080                                    |

## Pasos en Render
1. Sube esta carpeta a un repositorio de GitHub.
2. Render > New > Web Service > conecta el repositorio.
3. Language / Runtime: **Docker**. Plan: Free.
4. Agrega las variables de entorno de la tabla.
5. Create Web Service y espera el build (la primera vez tarda varios minutos).
