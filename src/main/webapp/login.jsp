<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%@ include file="conexion.jsp" %>
<%
	request.setCharacterEncoding("UTF-8");
	String error = null;
	boolean registro = "registro".equals(request.getParameter("modo"));
	if ("POST".equals(request.getMethod())) {
		String u = request.getParameter("usuario"), p = request.getParameter("clave");
		u = (u == null) ? "" : u.trim();
		if (u.length() < 3 || u.length() > 50 || p == null || p.length() < 6) {
			error = "El usuario necesita al menos 3 caracteres y la contraseña al menos 6.";
		} else if (registro && !p.equals(request.getParameter("clave2"))) {
			error = "Las contraseñas no coinciden.";
		} else try (Connection cn = conectar()) {
			prepararTablas(cn);
			if (registro) {
				byte[] sal = new byte[16];
				new java.security.SecureRandom().nextBytes(sal);
				try (PreparedStatement ps = cn.prepareStatement("INSERT INTO dbo.Cuentas (Usuario, Clave) SELECT ?, ? WHERE NOT EXISTS (SELECT 1 FROM dbo.Cuentas WHERE Usuario = ?)")) {
					ps.setString(1, u); ps.setString(2, cifrar(p, sal)); ps.setString(3, u);
					if (ps.executeUpdate() == 0) error = "Ese usuario ya existe. Elige otro.";
				}
			}
			if (error == null) {
				try (PreparedStatement ps = cn.prepareStatement("SELECT IdCuenta, Clave, IdUsuario FROM dbo.Cuentas WHERE Usuario = ?")) {
					ps.setString(1, u);
					try (ResultSet rs = ps.executeQuery()) {
						if (rs.next() && cifrar(p, Base64.getDecoder().decode(rs.getString(2).split(":")[0])).equals(rs.getString(2))) {
							request.changeSessionId();
							session.setAttribute("idCuenta", rs.getInt(1));
							session.setAttribute("idUsuario", rs.getInt(3));
							session.setAttribute("nombre", u);
							session.setAttribute("token", UUID.randomUUID().toString());
							response.sendRedirect("peliculas.jsp");
							return;
						}
						error = "Usuario o contraseña incorrectos.";
					}
				}
			}
		} catch (Exception e) {
			error = "Error de conexión: " + e.getMessage();
		}
	}
%>
<!DOCTYPE html>
<html><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>StreamFlix - Ingresar</title><link rel="stylesheet" href="estilo.css"></head>
<body>
<form class="acceso" method="post" action="login.jsp<%= registro ? "?modo=registro" : "" %>">
	<h1><%= registro ? "Crear cuenta" : "StreamFlix" %></h1>
	<% if (error != null) { %><div class="error"><%=esc(error)%></div><% } %>
	<input name="usuario" placeholder="Usuario" aria-label="Usuario" required>
	<input name="clave" type="password" placeholder="Contraseña (mínimo 6)" aria-label="Contraseña" required>
	<% if (registro) { %>
	<input name="clave2" type="password" placeholder="Repite la contraseña" aria-label="Repite la contraseña" required>
	<button class="principal">Registrarme</button>
	<a href="login.jsp">Ya tengo cuenta</a>
	<% } else { %>
	<button class="principal">Ingresar</button>
	<a href="login.jsp?modo=registro">Crear cuenta</a>
	<% } %>
</form>
</body></html>
