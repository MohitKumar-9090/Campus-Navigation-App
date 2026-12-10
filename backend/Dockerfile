# Stage 1: Build
FROM maven:3.9-eclipse-temurin-17-alpine AS build
WORKDIR /app
COPY pom.xml .
# Download dependencies first so a code change does not re-download them.
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q clean package -DskipTests

# Stage 2: Run
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar

# Render sends traffic to PORT (default 10000) and scans this port.
ENV PORT=8080
# Runs without an external database. Set SPRING_PROFILES_ACTIVE (empty) plus
# DB_URL / DB_USER / DB_PASSWORD in the dashboard to use MySQL instead.
ENV SPRING_PROFILES_ACTIVE=demo
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0"

EXPOSE 8080
ENTRYPOINT ["sh", "-c", "exec java -jar app.jar"]
