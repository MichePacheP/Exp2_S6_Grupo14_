# Imagen de la API. Dos etapas: compilar con el JDK y ejecutar solo con el JRE, sin las
# herramientas de compilación ni el código fuente.

# ---------- Etapa 1: compilación
FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN chmod +x mvnw && ./mvnw -B -q dependency:go-offline
COPY src/ src/
# Los tests se ejecutan fuera de la imagen (necesitan Docker para Testcontainers)
RUN ./mvnw -B -q package -DskipTests && cp target/*.jar app.jar

# ---------- Etapa 2: ejecución
FROM eclipse-temurin:21-jre
# Usuario sin privilegios: si alguien comprometiera la app, no sería root dentro del contenedor
RUN groupadd --system petsalud && useradd --system --gid petsalud --no-create-home petsalud
WORKDIR /app
COPY --from=build /workspace/app.jar app.jar
USER petsalud
EXPOSE 8081
# Docker marca el contenedor como "healthy" cuando la API acepta conexiones (sin instalar curl)
HEALTHCHECK --interval=10s --timeout=3s --start-period=40s --retries=3 \
    CMD bash -c 'echo > /dev/tcp/localhost/8081' || exit 1
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
