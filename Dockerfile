# Imagen del backend para Render (o cualquier servicio que ejecute contenedores).
# Etapa 1: compila el proyecto con Maven y Java 21.
FROM maven:3.9.9-eclipse-temurin-21 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn -q -B dependency:go-offline
COPY src ./src
RUN mvn -q -B -DskipTests package && cp target/perudeestacion-*.jar app.jar

# Etapa 2: solo el entorno de ejecucion (imagen mas liviana) y un usuario sin privilegios.
FROM eclipse-temurin:21-jre
WORKDIR /app
RUN useradd --system --uid 1001 app
COPY --from=build /app/app.jar app.jar
USER app
# Render asigna el puerto en la variable PORT (la app la lee en application.properties).
ENV PORT=8080
EXPOSE 8080
# Limita la memoria a la del plan gratuito (512 MB).
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-XX:+UseSerialGC", "-Xss512k", "-jar", "app.jar"]
