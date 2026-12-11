<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%@ include file="conexion.jsp" %>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>StreamFlix - Catálogo</title>
<style>
	body { font-family: Arial, sans-serif; margin: 20px; }
	table { border-collapse: collapse; }
	th, td { border: 1px solid #999; padding: 6px 10px; text-align: left; }
	th { background: #222; color: #fff; }
</style>
</head>
<body>
	<h1>StreamFlix - Catálogo</h1>
	<hr>
	<%
		// Usuario de prueba (opcional). Sin usuario = usuario nuevo, sin historial.
		int uid = 0;
		try { uid = Integer.parseInt(request.getParameter("u")); } catch (Exception e) { uid = 0; }
	%>
	<form method="get" action="peliculas.jsp">
		Usuario:
		<select name="u">
			<option value="0">(Usuario nuevo, sin historial)</option>
			<%
				try (Connection cn = conectar();
				     Statement st = cn.createStatement();
				     ResultSet rs = st.executeQuery("SELECT IdUsuario, Nombre, Apellido FROM dbo.Usuarios ORDER BY IdUsuario")) {
					while (rs.next()) {
						int idu = rs.getInt("IdUsuario");
			%>
			<option value="<%=idu%>" <%= (idu == uid) ? "selected" : "" %>><%=esc(rs.getString("Nombre"))%> <%=esc(rs.getString("Apellido"))%></option>
			<%
					}
				} catch (Exception e) {
					out.println("<option>Error: " + esc(e.getMessage()) + "</option>");
				}
			%>
		</select>
		<input type="submit" value="Cambiar">
	</form>
	<hr>
	<%
		Map<Integer,String> generos = new HashMap<Integer,String>();
		List<Object[]> filas = new ArrayList<Object[]>();
		try (Connection cn = conectar()) {
			// Géneros de cada película, unidos en un solo texto
			try (Statement st = cn.createStatement();
			     ResultSet rs = st.executeQuery("SELECT pg.IdPelicula, g.Nombre FROM dbo.PeliculaGenero pg JOIN dbo.Generos g ON g.IdGenero = pg.IdGenero ORDER BY pg.IdPelicula, g.Nombre")) {
				while (rs.next()) {
					int idp = rs.getInt(1);
					String antes = generos.get(idp);
					generos.put(idp, (antes == null ? "" : antes + ", ") + rs.getString(2));
				}
			}
			// Catálogo
			try (Statement st = cn.createStatement();
			     ResultSet rs = st.executeQuery("SELECT IdPelicula, Titulo, Tipo, AnioEstreno, PosterUrl FROM dbo.Peliculas ORDER BY Titulo")) {
				while (rs.next()) {
					filas.add(new Object[]{ rs.getInt(1), rs.getString(2), rs.getString(3), rs.getInt(4), rs.getString(5) });
				}
			}
		} catch (Exception e) {
			out.println("<p style='color:red'>Error de conexión: " + esc(e.getMessage()) + "</p>");
		}
		out.print("Cantidad de títulos: " + filas.size());
	%>
	<table>
		<tr>
			<th>Portada</th>
			<th>Título</th>
			<th>Tipo</th>
			<th>Año</th>
			<th>Géneros</th>
			<th>Recomendaciones</th>
		</tr>
		<%
			for (Object[] f : filas) {
				int idp = (Integer) f[0];
		%>
		<tr>
			<%=celdaPortada((String) f[4])%>
			<td><%=esc((String) f[1])%></td>
			<td><%=f[2]%></td>
			<td><%=f[3]%></td>
			<td><%=esc(generos.get(idp))%></td>
			<td><a href="similares.jsp?id=<%=idp%><%= (uid > 0) ? "&u=" + uid : "" %>">Ver similares</a></td>
		</tr>
		<%
			}
		%>
	</table>
	<hr>
	<p><small>Portadas: This product uses the TMDB API but is not endorsed or certified by TMDB.</small></p>
</body>
</html>
