<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.util.regex.*, java.net.*, java.net.http.*" %>
<%@ include file="conexion.jsp" %>
<%
	if (session.getAttribute("idCuenta") == null) { response.sendRedirect("login.jsp"); return; }
	String key = System.getenv("TMDB_API_KEY");
%>
<!DOCTYPE html>
<html><head><meta charset="UTF-8"><title>Cargar portadas</title><link rel="stylesheet" href="estilo.css"></head>
<body>
<h1>Cargar portadas</h1>
<%
	if (key == null || key.trim().isEmpty()) {
		out.println("<p class='error'>Falta la variable TMDB_API_KEY en Render.</p>");
	} else try (Connection cn = conectar()) {
		// Solo los títulos que todavía no tienen portada
		List<String[]> faltan = new ArrayList<String[]>();
		try (Statement st = cn.createStatement(); ResultSet rs = st.executeQuery("SELECT IdPelicula, Titulo, Tipo, AnioEstreno FROM dbo.Peliculas WHERE PosterUrl IS NULL OR PosterUrl = ''")) {
			while (rs.next()) faltan.add(new String[]{ rs.getString(1), rs.getString(2), rs.getString(3), rs.getString(4) });
		}
		HttpClient web = HttpClient.newHttpClient();
		Pattern patron = Pattern.compile("\"poster_path\":\"([^\"]+)\"");
		int listas = 0;
		for (String[] p : faltan) {
			boolean serie = "Serie".equals(p[2]);
			String url = "https://api.themoviedb.org/3/search/" + (serie ? "tv" : "movie") + "?api_key=" + key.trim()
			           + "&language=es-ES&query=" + URLEncoder.encode(p[1], "UTF-8")
			           + (serie ? "&first_air_date_year=" : "&year=") + p[3];
			HttpResponse<String> r = web.send(HttpRequest.newBuilder(URI.create(url)).build(), HttpResponse.BodyHandlers.ofString());
			if (r.statusCode() == 401) { out.println("<p class='error'>La clave de TMDB no es válida.</p>"); break; }
			Matcher m = patron.matcher(r.body());
			if (m.find()) {
				try (PreparedStatement ps = cn.prepareStatement("UPDATE dbo.Peliculas SET PosterUrl = ? WHERE IdPelicula = ?")) {
					ps.setString(1, "https://image.tmdb.org/t/p/w500" + m.group(1).replace("\\/", "/"));
					ps.setInt(2, Integer.parseInt(p[0]));
					ps.executeUpdate();
					listas++;
				}
			} else {
				out.println("<p>No se encontró: " + esc(p[1]) + "</p>");
			}
		}
		out.println("<p>Portadas agregadas: " + listas + " de " + faltan.size() + "</p>");
	} catch (Exception e) {
		out.println("<p class='error'>Error: " + esc(e.getClass().getSimpleName()) + "</p>");
	}
%>
<p><a href="peliculas.jsp">Volver al catálogo</a></p>
</body></html>
