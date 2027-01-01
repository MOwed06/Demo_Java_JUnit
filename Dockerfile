# ---- Stage 1: build the jar with Maven and JDK 21 ----
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build

# Copy the pom first so dependencies are cached until pom.xml changes
COPY pom.xml .
RUN mvn -B dependency:go-offline

COPY src ./src
# Tests use the real database, so they run in CI / "mvn test" rather than here
RUN mvn -B clean package -DskipTests

# ---- Stage 2: run the jar on a smaller, JRE-only image ----
FROM eclipse-temurin:21-jre
WORKDIR /app

# Run as an unprivileged user that can write to /app/data and /app/logs
RUN useradd --system --no-create-home appuser \
    && mkdir logs \
    && chown appuser /app logs

COPY --from=build /build/target/LittleBooks-1.0-SNAPSHOT.jar app.jar
# The app reads data/ (SQLite database and JSON messages) relative to /app
COPY --chown=appuser data ./data

USER appuser
ENTRYPOINT ["java", "-jar", "app.jar"]
