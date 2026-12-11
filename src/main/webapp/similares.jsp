<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%@ page import="weka.classifiers.trees.J48" %>
<%@ page import="weka.core.Attribute" %>
<%@ page import="weka.core.DenseInstance" %>
<%@ page import="weka.core.Instance" %>
<%@ page import="weka.core.Instances" %>
<%@ include file="conexion.jsp" %>
<%!
	// Agrega un valor al conjunto de una clave (para géneros, directores y actores)
	private <T> void agregar(Map<Integer,Set<T>> mapa, int clave, T valor) {
		Set<T> s = mapa.get(clave);
		if (s == null) {
			s = new LinkedHashSet<T>();
			mapa.put(clave, s);
		}
		s.add(valor);
	}

	// Cuántos elementos tienen en común dos conjuntos
	private int comunes(Set<?> a, Set<?> b) {
		if (a == null || b == null) return 0;
		int n = 0;
		for (Object o : a) {
			if (b.contains(o)) n++;
		}
		return n;
	}

	// Nombres de personas a partir de sus ids
	private String nombres(Set<Integer> ids, Map<Integer,String> personas) {
		if (ids == null) return "";
		List<String> lista = new ArrayList<String>();
		for (Integer id : ids) lista.add(personas.get(id));
		return unir(lista);
	}

	// Convierte una película en una instancia de Weka (una fila para J48)
	private Instance crearInstancia(Instances datos, List<String> listaGeneros, Set<String> gens, String tipo, int anio) {
		Instance fila = new DenseInstance(datos.numAttributes());
		fila.setDataset(datos);
		int k = 0;
		for (String g : listaGeneros) {
			fila.setValue(k, (gens != null && gens.contains(g)) ? "Si" : "No");
			k++;
		}
		fila.setValue(k, tipo);
		fila.setValue(k + 1, anio);
		return fila;
	}
%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>StreamFlix - Películas similares</title>
<style>
	body { font-family: Arial, sans-serif; margin: 20px; }
	table { border-collapse: collapse; }
	th, td { border: 1px solid #999; padding: 6px 10px; text-align: left; }
	th { background: #222; color: #fff; }
	pre { background: #f4f4f4; padding: 10px; }
</style>
</head>
<body>
	<%
		int idSel = 0;
		int uid = 0;
		try { idSel = Integer.parseInt(request.getParameter("id")); } catch (Exception e) { idSel = 0; }
		try { uid = Integer.parseInt(request.getParameter("u")); } catch (Exception e) { uid = 0; }
		String qs = (uid > 0) ? "&u=" + uid : "";

		// ---------- 1. LEEMOS LOS DATOS DESDE LA BASE DE DATOS (SOMEE) ----------
		Map<Integer,String[]> info = new LinkedHashMap<Integer,String[]>();   // titulo, tipo, año, portada
		Map<Integer,Set<String>> generos = new HashMap<Integer,Set<String>>();
		Map<Integer,Set<Integer>> directores = new HashMap<Integer,Set<Integer>>();
		Map<Integer,Set<Integer>> actores = new HashMap<Integer,Set<Integer>>();
		Map<Integer,String> personas = new HashMap<Integer,String>();
		List<String> listaGeneros = new ArrayList<String>();
		Map<Integer,Integer> notas = new HashMap<Integer,Integer>();          // calificaciones del usuario
		Set<Integer> vistas = new HashSet<Integer>();                         // películas que ya vio
		String error = null;

		try (Connection cn = conectar()) {
			try (Statement st = cn.createStatement();
			     ResultSet rs = st.executeQuery("SELECT IdPelicula, Titulo, Tipo, AnioEstreno, PosterUrl FROM dbo.Peliculas ORDER BY IdPelicula")) {
				while (rs.next()) {
					info.put(rs.getInt(1), new String[]{ rs.getString(2), rs.getString(3), String.valueOf(rs.getInt(4)), rs.getString(5) });
				}
			}
			try (Statement st = cn.createStatement();
			     ResultSet rs = st.executeQuery("SELECT Nombre FROM dbo.Generos ORDER BY IdGenero")) {
				while (rs.next()) {
					listaGeneros.add(rs.getString(1));
				}
			}
			try (Statement st = cn.createStatement();
			     ResultSet rs = st.executeQuery("SELECT pg.IdPelicula, g.Nombre FROM dbo.PeliculaGenero pg JOIN dbo.Generos g ON g.IdGenero = pg.IdGenero")) {
				while (rs.next()) {
					agregar(generos, rs.getInt(1), rs.getString(2));
				}
			}
			try (Statement st = cn.createStatement();
			     ResultSet rs = st.executeQuery("SELECT pp.IdPelicula, pp.IdPersona, pp.Rol, pe.Nombre FROM dbo.PeliculaPersona pp JOIN dbo.Personas pe ON pe.IdPersona = pp.IdPersona")) {
				while (rs.next()) {
					int idp = rs.getInt(1);
					int idPersona = rs.getInt(2);
					personas.put(idPersona, rs.getString(4));
					if ("Director".equals(rs.getString(3))) {
						agregar(directores, idp, idPersona);
					} else {
						agregar(actores, idp, idPersona);
					}
				}
			}
			if (uid > 0) {
				try (PreparedStatement ps = cn.prepareStatement("SELECT IdPelicula, Puntuacion FROM dbo.Calificaciones WHERE IdUsuario = ?")) {
					ps.setInt(1, uid);
					try (ResultSet rs = ps.executeQuery()) {
						while (rs.next()) {
							notas.put(rs.getInt(1), rs.getInt(2));
						}
					}
				}
				try (PreparedStatement ps = cn.prepareStatement("SELECT IdPelicula FROM dbo.HistorialVisualizacion WHERE IdUsuario = ?")) {
					ps.setInt(1, uid);
					try (ResultSet rs = ps.executeQuery()) {
						while (rs.next()) {
							vistas.add(rs.getInt(1));
						}
					}
				}
			}
		} catch (Exception e) {
			error = e.getMessage();
		}
	%>
	<%
		if (error != null) {
	%>
	<p style="color:red">Error de conexión: <%=esc(error)%></p>
	<p><a href="peliculas.jsp">Volver al catálogo</a></p>
	<%
		} else if (!info.containsKey(idSel)) {
	%>
	<p>No se encontró la película solicitada.</p>
	<p><a href="peliculas.jsp">Volver al catálogo</a></p>
	<%
		} else {
			String[] sel = info.get(idSel);
	%>
	<h1>Película seleccionada</h1>
	<hr>
	<table>
		<tr>
			<%=celdaPortada(sel[3])%>
			<td>
				<ul>
					<li>Título: <%=esc(sel[0])%></li>
					<li>Tipo: <%=esc(sel[1])%></li>
					<li>Año: <%=sel[2]%></li>
					<li>Géneros: <%=esc(unir(generos.get(idSel)))%></li>
					<li>Director: <%=esc(nombres(directores.get(idSel), personas))%></li>
					<li>Actores: <%=esc(nombres(actores.get(idSel), personas))%></li>
				</ul>
			</td>
		</tr>
	</table>
	<hr>
	<%
			// ---------- 2. PELÍCULAS SIMILARES (análisis de contenido) ----------
			// Puntaje = 2 por cada género en común + 3 si tienen el mismo director
			//           + 1 por cada actor en común (+0.5 si son del mismo tipo)
			Set<String> gSel = generos.get(idSel);
			Set<Integer> dSel = directores.get(idSel);
			Set<Integer> aSel = actores.get(idSel);
			final Map<Integer,Double> puntaje = new HashMap<Integer,Double>();
			List<Integer> similares = new ArrayList<Integer>();
			for (Integer idp : info.keySet()) {
				if (idp.intValue() == idSel) continue;
				double base = 2.0 * comunes(gSel, generos.get(idp))
				            + 3.0 * comunes(dSel, directores.get(idp))
				            + 1.0 * comunes(aSel, actores.get(idp));
				if (base <= 0) continue;
				if (info.get(idp)[1].equals(sel[1])) base += 0.5;
				puntaje.put(idp, base);
				similares.add(idp);
			}
			Collections.sort(similares, new Comparator<Integer>() {
				public int compare(Integer a, Integer b) {
					return Double.compare(puntaje.get(b), puntaje.get(a));
				}
			});
	%>
	<h2>Películas similares</h2>
	<%
			if (similares.isEmpty()) {
	%>
	<p>No hay películas similares.</p>
	<%
			} else {
	%>
	<table>
		<tr>
			<th>Portada</th>
			<th>Título</th>
			<th>Tipo</th>
			<th>Año</th>
			<th>Géneros</th>
			<th>Puntaje de similitud</th>
		</tr>
		<%
				for (int i = 0; i < Math.min(6, similares.size()); i++) {
					int idp = similares.get(i);
					String[] m = info.get(idp);
		%>
		<tr>
			<%=celdaPortada(m[3])%>
			<td><a href="similares.jsp?id=<%=idp%><%=qs%>"><%=esc(m[0])%></a></td>
			<td><%=esc(m[1])%></td>
			<td><%=m[2]%></td>
			<td><%=esc(unir(generos.get(idp)))%></td>
			<td><%=puntaje.get(idp)%></td>
		</tr>
		<%
				}
		%>
	</table>
	<%
			}
	%>
	<hr>
	<h2>Recomendadas para el usuario (J48)</h2>
	<%
			if (uid <= 0) {
	%>
	<p>Usuario nuevo: todavía no tiene historial para entrenar el árbol J48, por eso solo se muestran las películas similares.
	Elige un usuario en el <a href="peliculas.jsp">catálogo</a> para ver las recomendaciones personalizadas.</p>
	<%
			} else if (notas.size() < 10) {
	%>
	<p>Este usuario tiene solo <%=notas.size()%> calificaciones. Se necesitan al menos 10 para entrenar el J48.</p>
	<%
			} else {
				// ---------- 3. CONJUNTO DE ENTRENAMIENTO CON LAS CALIFICACIONES DEL USUARIO ----------
				ArrayList<Attribute> atributos = new ArrayList<Attribute>();
				for (String g : listaGeneros) {
					atributos.add(new Attribute(g, Arrays.asList("No", "Si")));
				}
				atributos.add(new Attribute("Tipo", Arrays.asList("Pelicula", "Serie")));
				atributos.add(new Attribute("Anio"));
				atributos.add(new Attribute("LeGusta", Arrays.asList("Si", "No")));

				Instances datos = new Instances("calificaciones_usuario_" + uid, atributos, 0);
				datos.setClassIndex(datos.numAttributes() - 1); //ESTABLECEMOS EL INDICE DE LA COLUMNA QUE CONTIENE LA VARIABLE OBJETIVO

				int cantSi = 0;
				int cantNo = 0;
				for (Map.Entry<Integer,Integer> n : notas.entrySet()) {
					String[] m = info.get(n.getKey());
					if (m == null) continue;
					Instance fila = crearInstancia(datos, listaGeneros, generos.get(n.getKey()), m[1], Integer.parseInt(m[2]));
					boolean gusta = n.getValue() >= 4;   // 4 o 5 = le gusta
					fila.setClassValue(gusta ? "Si" : "No");
					datos.add(fila);
					if (gusta) cantSi++; else cantNo++;
				}

				if (cantSi == 0 || cantNo == 0) {
	%>
	<p>Las calificaciones de este usuario son todas iguales (todas positivas o todas negativas); el árbol no puede aprender diferencias.</p>
	<%
				} else {
					J48 modelo = new J48();
					modelo.buildClassifier(datos); //ENTRENAMOS AL MODELO

					// Candidatas: las 20 más similares que el usuario aún no ha visto ni calificado
					List<Integer> candidatas = new ArrayList<Integer>();
					for (Integer idp : similares) {
						if (candidatas.size() >= 20) break;
						if (notas.containsKey(idp) || vistas.contains(idp)) continue;
						candidatas.add(idp);
					}

					// J48 decide si a este usuario le gustaría cada candidata
					final Map<Integer,Double> probSi = new HashMap<Integer,Double>();
					int iSi = datos.classAttribute().indexOfValue("Si");
					List<Integer> aprobadas = new ArrayList<Integer>();
					for (Integer idp : candidatas) {
						String[] m = info.get(idp);
						Instance cand = crearInstancia(datos, listaGeneros, generos.get(idp), m[1], Integer.parseInt(m[2]));
						double[] dist = modelo.distributionForInstance(cand);
						probSi.put(idp, dist[iSi]);
						if (dist[iSi] >= 0.5) aprobadas.add(idp);
					}
					Collections.sort(aprobadas, new Comparator<Integer>() {
						public int compare(Integer a, Integer b) {
							return Double.compare(probSi.get(b), probSi.get(a));
						}
					});

					if (aprobadas.isEmpty()) {
	%>
	<p>Ninguna de las películas similares parece gustarle a este usuario según el árbol.</p>
	<%
					} else {
	%>
	<table>
		<tr>
			<th>Portada</th>
			<th>Título</th>
			<th>Tipo</th>
			<th>Año</th>
			<th>Géneros</th>
			<th>Probabilidad de que le guste</th>
		</tr>
		<%
						for (int i = 0; i < Math.min(6, aprobadas.size()); i++) {
							int idp = aprobadas.get(i);
							String[] m = info.get(idp);
							int pct = (int) Math.round(probSi.get(idp) * 100);
		%>
		<tr>
			<%=celdaPortada(m[3])%>
			<td><a href="similares.jsp?id=<%=idp%><%=qs%>"><%=esc(m[0])%></a></td>
			<td><%=esc(m[1])%></td>
			<td><%=m[2]%></td>
			<td><%=esc(unir(generos.get(idp)))%></td>
			<td><%=pct%> %</td>
		</tr>
		<%
						}
		%>
	</table>
	<%
					}
	%>
	<h3>Árbol J48 entrenado con las calificaciones del usuario</h3>
	<p>Le gusta = calificó con 4 o 5 (<%=cantSi%> películas). No le gusta = calificó con 3 o menos (<%=cantNo%> películas).</p>
	<pre><%=esc(modelo.toString())%></pre>
	<%
				}
			}
	%>
	<hr>
	<p><a href="peliculas.jsp<%= (uid > 0) ? "?u=" + uid : "" %>">Volver al catálogo</a></p>
	<%
		}
	%>
</body>
</html>
