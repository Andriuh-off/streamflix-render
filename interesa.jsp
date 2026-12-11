<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%@ include file="conexion.jsp" %>
<%
	Integer cuenta = (Integer) session.getAttribute("idCuenta");
	if (cuenta == null) { response.sendRedirect("login.jsp"); return; }
	if (!"POST".equals(request.getMethod()) || !session.getAttribute("token").equals(request.getParameter("token"))) {
		response.sendRedirect("peliculas.jsp"); return;
	}
	int id = Integer.parseInt(request.getParameter("id"));
	try (Connection cn = conectar()) {
		// Si ya estaba marcada se quita; si no, se agrega
		try (PreparedStatement ps = cn.prepareStatement("DELETE FROM dbo.MeInteresa WHERE IdCuenta = ? AND IdPelicula = ?; IF @@ROWCOUNT = 0 INSERT INTO dbo.MeInteresa VALUES (?, ?)")) {
			ps.setInt(1, cuenta); ps.setInt(2, id); ps.setInt(3, cuenta); ps.setInt(4, id);
			ps.execute();
		}
	}
	response.sendRedirect("detalle".equals(request.getParameter("volver")) ? "similares.jsp?id=" + id : "peliculas.jsp");
%>
