# ---- 1) Compilar el WAR con Maven (descarga Weka y el driver de SQL Server) ----
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN mvn -B -q package -DskipTests

# ---- 2) Servidor Tomcat 10.1 (Jakarta, igual que Dynamic Web Module 5.0) ----
FROM tomcat:10.1-jdk17-temurin
RUN rm -rf /usr/local/tomcat/webapps/*
COPY --from=build /app/target/ROOT.war /usr/local/tomcat/webapps/ROOT.war

# Solo si la conexion a Somee falla con un error de TLS / protocolo,
# quita el '#' de la siguiente linea (permite TLS 1.0 y 1.1 en Java):
# RUN sed -i 's/TLSv1, //; s/TLSv1.1, //' "$JAVA_HOME/conf/security/java.security"

# Limita la memoria para el plan gratuito de Render (512 MB)
ENV CATALINA_OPTS="-Xms64m -Xmx320m"

EXPOSE 8080
CMD ["catalina.sh", "run"]
