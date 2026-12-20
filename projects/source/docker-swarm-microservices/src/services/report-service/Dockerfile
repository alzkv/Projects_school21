# Multi-stage build для оптимизации размера
FROM eclipse-temurin:8-jdk-alpine AS builder

WORKDIR /app

# 1. Копируем Wrapper и конфигурацию
COPY mvnw .
COPY .mvn/ .mvn/
RUN chmod +x ./mvnw

# 2. Копируем pom.xml для кэширования зависимостей
COPY pom.xml .

# 3. Скачиваем зависимости используя Wrapper
RUN ./mvnw dependency:go-offline -B

# 4. Копируем исходный код и собираем
COPY src/ ./src/
RUN ./mvnw package -DskipTests

# Финальный образ
FROM eclipse-temurin:8-jre-alpine

# Устанавливаем bash для wait-for-it.sh
RUN apk add --no-cache bash

WORKDIR /app

# Копируем wait-for-it скрипт
COPY wait-for-it.sh .
RUN chmod +x wait-for-it.sh

# Копируем собранный JAR
COPY --from=builder /app/target/*.jar app.jar

# Создаем не-root пользователя
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
USER appuser

# EXPOSE 8080

CMD ["java", "-jar", "app.jar"]
