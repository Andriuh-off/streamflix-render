<%!
    // ===== DATOS DE CONEXION A SOMEE =====
    // En Render se leen de las variables de entorno (no se escriben claves en el codigo).
    // Para probar en tu PC con Eclipse, cambia los valores por defecto (2do parametro).
    private static String env(String clave, String porDefecto) {
        String v = System.getenv(clave);
        return (v == null || v.length() == 0) ? porDefecto : v;
    }

    private static final String SERVIDOR = env("DB_SERVIDOR", "TU_SERVIDOR.mssql.somee.com");
    private static final String BASE     = env("DB_BASE",     "TU_BASE_DE_DATOS");
    private static final String USUARIO  = env("DB_USUARIO",  "TU_USUARIO");
    private static final String CLAVE    = env("DB_CLAVE",    "TU_CLAVE");

    // Abre la conexion JDBC a SQL Server (el driver viene en WEB-INF/lib por Maven)
    private Connection conectar() throws Exception {
        Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
        String url = "jdbc:sqlserver://" + SERVIDOR + ";databaseName=" + BASE
                   + ";encrypt=true;trustServerCertificate=true;loginTimeout=30";
        return DriverManager.getConnection(url, USUARIO, CLAVE);
    }

    // Evita que un texto rompa el HTML
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    // Une una coleccion en un texto separado por comas
    private String unir(Collection<?> c) {
        if (c == null) return "";
        StringBuilder sb = new StringBuilder();
        for (Object o : c) {
            if (sb.length() > 0) sb.append(", ");
            sb.append(o);
        }
        return sb.toString();
    }

    // Celda de tabla con la portada (o un texto si aun no tiene)
    private String celdaPortada(String url) {
        if (url == null || url.length() == 0) return "<td><small>Sin portada</small></td>";
        return "<td><img src=\"" + esc(url) + "\" alt=\"Portada\" height=\"90\"></td>";
    }
%>
