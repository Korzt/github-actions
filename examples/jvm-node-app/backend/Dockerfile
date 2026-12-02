FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /app
COPY gradle/ gradle/
COPY gradlew settings.gradle.kts build.gradle.kts ./
COPY src/ src/
RUN chmod +x gradlew && ./gradlew --no-daemon jar

FROM eclipse-temurin:21-jre-alpine
COPY --from=build /app/build/libs/jvm-node-app.jar /app/app.jar
USER 10001:10001
EXPOSE 8080
CMD ["java", "-jar", "/app/app.jar"]
