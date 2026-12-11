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

    // Crea las tablas nuevas la primera vez (no modifica las que ya existen)
    private void prepararTablas(Connection cn) throws Exception {
        try (java.sql.Statement st = cn.createStatement()) {
            st.execute("IF OBJECT_ID('dbo.Cuentas') IS NULL CREATE TABLE dbo.Cuentas (IdCuenta INT IDENTITY PRIMARY KEY, Usuario NVARCHAR(50) NOT NULL UNIQUE, Clave NVARCHAR(200) NOT NULL, IdUsuario INT NULL)");
            st.execute("IF OBJECT_ID('dbo.MeInteresa') IS NULL CREATE TABLE dbo.MeInteresa (IdCuenta INT NOT NULL, IdPelicula INT NOT NULL, PRIMARY KEY (IdCuenta, IdPelicula))");
        }
    }

    // Las contraseñas se guardan cifradas (PBKDF2), nunca en texto
    private String cifrar(String clave, byte[] sal) throws Exception {
        javax.crypto.spec.PBEKeySpec spec = new javax.crypto.spec.PBEKeySpec(clave.toCharArray(), sal, 120000, 256);
        byte[] h = javax.crypto.SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
        java.util.Base64.Encoder b = java.util.Base64.getEncoder();
        return b.encodeToString(sal) + ":" + b.encodeToString(h);
    }

    private java.util.Set<Integer> meInteresa(Connection cn, int idCuenta) throws Exception {
        java.util.Set<Integer> ids = new java.util.LinkedHashSet<Integer>();
        try (java.sql.PreparedStatement ps = cn.prepareStatement("SELECT IdPelicula FROM dbo.MeInteresa WHERE IdCuenta = ?")) {
            ps.setInt(1, idCuenta);
            try (java.sql.ResultSet rs = ps.executeQuery()) {
                while (rs.next()) ids.add(rs.getInt(1));
            }
        }
        return ids;
    }

    private String botonInteresa(int idp, boolean activo, Object token, String volver) {
        return "<form method=\"post\" action=\"interesa.jsp\"><input type=\"hidden\" name=\"id\" value=\"" + idp
             + "\"><input type=\"hidden\" name=\"token\" value=\"" + token + "\"><input type=\"hidden\" name=\"volver\" value=\"" + volver
             + "\"><button" + (activo ? " class=\"activo\">&#10003; Te interesa" : ">Me interesa") + "</button></form>";
    }
%>
