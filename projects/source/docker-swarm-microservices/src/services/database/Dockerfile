FROM postgres:15-alpine

# Копируем скрипт инициализации БД
COPY init.sql /docker-entrypoint-initdb.d/

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD pg_isready -U postgres

EXPOSE 5432
