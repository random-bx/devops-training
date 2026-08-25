FROM maven:3.9.9-eclipse-temurin-21 AS build

WORKDIR /build
COPY app/api/pom.xml .
RUN mvn -q -DskipTests dependency:go-offline
COPY app/api/src ./src
RUN mvn -q -DskipTests package

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /build/target/nimbuscart-api-1.0.0.jar app.jar

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
