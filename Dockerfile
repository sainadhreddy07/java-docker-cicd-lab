# Stage 1: compile, test and package the Java application.
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /workspace

# Copy dependency manifest first so Docker can cache dependency downloads.
COPY pom.xml .
RUN mvn -B dependency:go-offline

COPY src ./src
RUN mvn -B clean package

# Stage 2: run only the packaged JAR on a smaller Java runtime image.
FROM eclipse-temurin:17-jre
WORKDIR /app

RUN useradd --system --uid 10001 appuser
COPY --from=build /workspace/target/hello-api-1.0.0.jar app.jar

USER appuser
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
