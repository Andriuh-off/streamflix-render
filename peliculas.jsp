<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%@ include file="conexion.jsp" %>
<%
	Integer cuenta = (Integer) session.getAttribute("idCuenta");
	if (cuenta == null) { response.sendRedirect("login.jsp"); return; }
	Object token = session.getAttribute("token");
	Map<Integer,String[]> info = new LinkedHashMap<Integer,String[]>();   // titulo, año, portada, tipo
	Map<Integer,Map<String,Integer>> rasgos = new HashMap<Integer,Map<String,Integer>>();  // rasgo -> peso
	Set<Integer> gustan = new HashSet<Integer>();
	String error = null;
	try (Connection cn = conectar()) {
		prepararTablas(cn);
		gustan = meInteresa(cn, cuenta);
		try (Statement st = cn.createStatement(); ResultSet rs = st.executeQuery("SELECT IdPelicula, Titulo, AnioEstreno, PosterUrl, Tipo FROM dbo.Peliculas ORDER BY Titulo")) {
			while (rs.next()) {
				info.put(rs.getInt(1), new String[]{ rs.getString(2), rs.getString(3), rs.getString(4), rs.getString(5) });
				rasgos.put(rs.getInt(1), new HashMap<String,Integer>());
			}
		}
		// Pesos: 2 por género, 3 por director, 1 por actor
		String sql = "SELECT IdPelicula, CONCAT('G', IdGenero), 2 FROM dbo.PeliculaGenero UNION ALL "
		           + "SELECT IdPelicula, CONCAT('P', IdPersona), CASE WHEN Rol = 'Director' THEN 3 ELSE 1 END FROM dbo.PeliculaPersona";
		try (Statement st = cn.createStatement(); ResultSet rs = st.executeQuery(sql)) {
			while (rs.next()) {
				Map<String,Integer> m = rasgos.get(rs.getInt(1));
				if (m != null) m.put(rs.getString(2), rs.getInt(3));
			}
		}
	} catch (Exception e) {
		error = e.getMessage();
	}

	// Recomendaciones: cuánto se parece cada título a los marcados con "Me interesa"
	final Map<Integer,Integer> puntos = new HashMap<Integer,Integer>();
	List<Integer> recomendadas = new ArrayList<Integer>();
	for (Integer idp : info.keySet()) {
		if (gustan.contains(idp)) continue;
		int total = 0;
		for (Integer g : gustan) {
			Map<String,Integer> otro = rasgos.get(g);
			if (otro == null) continue;
			for (Map.Entry<String,Integer> r : rasgos.get(idp).entrySet()) {
				if (otro.containsKey(r.getKey())) total += r.getValue();
			}
		}
		if (total > 0) { puntos.put(idp, total); recomendadas.add(idp); }
	}
	Collections.sort(recomendadas, new Comparator<Integer>() {
		public int compare(Integer a, Integer b) { return puntos.get(b) - puntos.get(a); }
	});
	if (recomendadas.size() > 6) recomendadas = recomendadas.subList(0, 6);

	Map<String,Collection<Integer>> secciones = new LinkedHashMap<String,Collection<Integer>>();
	if (!recomendadas.isEmpty()) secciones.put("Recomendadas para ti", recomendadas);
	secciones.put("Catálogo", info.keySet());
%>
<!DOCTYPE html>
<html><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>StreamFlix - Catálogo</title><link rel="stylesheet" href="estilo.css"></head>
<body>
<header><h1>StreamFlix</h1><div>Hola, <%=esc((String) session.getAttribute("nombre"))%> | <a href="logout.jsp">Cerrar sesión</a></div></header>
<% if (error != null) { %><p class="error">Error de conexión: <%=esc(error)%></p><% } %>
<% if (gustan.isEmpty()) { %><p>Marca "Me interesa" en un título y te recomendaremos contenido parecido.</p><% } %>
<% for (Map.Entry<String,Collection<Integer>> s : secciones.entrySet()) { %>
<h2><%=s.getKey()%></h2>
<div class="grid">
<% for (Integer idp : s.getValue()) { String[] m = info.get(idp); %>
	<div class="card">
		<a href="similares.jsp?id=<%=idp%>">
		<% if (m[2] == null || m[2].isEmpty()) { %><span class="sinimg">Sin portada</span><% } else { %><img src="<%=esc(m[2])%>" alt="<%=esc(m[0])%>" loading="lazy"><% } %>
		</a>
		<p><%=esc(m[0])%><br><small><%=esc(m[3])%>, <%=m[1]%></small></p>
		<%=botonInteresa(idp, gustan.contains(idp), token, "catalogo")%>
	</div>
<% } %>
</div>
<% } %>
<p><small>Portadas: This product uses the TMDB API but is not endorsed or certified by TMDB.</small></p>
</body></html>
