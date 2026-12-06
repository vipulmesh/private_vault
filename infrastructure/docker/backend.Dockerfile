FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace
COPY backend/pom.xml pom.xml
COPY backend/mvnw mvnw
COPY backend/.mvn .mvn
COPY backend/src src
RUN chmod +x mvnw && ./mvnw -DskipTests package

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /workspace/target/backend-*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/app.jar"]
