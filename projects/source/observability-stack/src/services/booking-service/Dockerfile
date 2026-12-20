# Multi-stage build для оптимизации размера
FROM maven:3.8-eclipse-temurin-8 AS builder

WORKDIR /app

# 1. Копируем pom.xml для кэширования зависимостей
COPY pom.xml .

# 2. Скачиваем зависимости
RUN mvn dependency:go-offline -B

# 3. Копируем исходный код и собираем
COPY src/ ./src/
RUN mvn package -DskipTests

# Финальный образ (не-alpine — bash уже есть, DNS стабильный)
FROM eclipse-temurin:8-jre

WORKDIR /app

# Копируем wait-for-it скрипт
COPY wait-for-it.sh .
RUN chmod +x wait-for-it.sh

# Копируем собранный JAR
COPY --from=builder /app/target/*.jar app.jar

# Создаем не-root пользователя
RUN groupadd -r appgroup && useradd -r -g appgroup appuser
USER appuser

CMD ["java", "-jar", "app.jar"]
