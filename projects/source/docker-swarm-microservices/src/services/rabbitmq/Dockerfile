FROM rabbitmq:3.11.28-management-alpine

# Добавляем healthcheck для мониторинга состояния
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD rabbitmq-diagnostics -q ping

# Создаем пользователя (опционально, можно использовать guest/guest)
RUN rabbitmq-plugins enable --offline rabbitmq_management

EXPOSE 5672 15672
