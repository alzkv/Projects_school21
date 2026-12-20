## Part 1. Получение метрик и логов

### Задание

### 1. Использовать Docker Swarm из первого проекта. 
- У нас есть 7 Java-микросервисов (бронирование отелей), которые работают в Docker Swarm кластере.
![поднятый кластер](images/part1.1.png)  

### 2. Написать при помощи библиотеки Micrometer сборщики следующих метрик приложения: 
   - количество отправленных сообщений в rabbitmq;
   - количество обработанных сообщений в rabbitmq;
   - количество бронирований;
   - количество полученных запросов на gateway;
   - количество полученных запросов на авторизацию пользователей.

### Что изменено в Java-сервисах

#### 1. Добавлены зависимости в pom.xml (все 7 сервисов)

**Файлы:** `services/*/pom.xml`

Добавлены две библиотеки:
- **spring-boot-starter-actuator** — это встроенный модуль Spring Boot, который открывает специальные HTTP-эндпоинты для мониторинга. Например, `/actuator/health` покажет жив ли сервис, а `/actuator/prometheus` отдаст все метрики в формате, который Prometheus умеет читать.
- **micrometer-registry-prometheus** — это "переводчик". Micrometer собирает метрики внутри Java-приложения (сколько запросов, сколько памяти JVM использует, время ответа и т.д.), а этот модуль переводит их в формат Prometheus.

Версии указывать не нужно — Spring Boot сам подтянет совместимые через свой BOM (Bill of Materials).

 Настроен application.properties (все 7 сервисов)

**Файлы:** `services/*/src/main/resources/application.properties`

Добавлено в конец каждого файла:
```properties
management.endpoints.web.exposure.include=prometheus,health,info
management.endpoint.prometheus.enabled=true
management.metrics.export.prometheus.enabled=true
```

Что это значит:
- **exposure.include** — какие actuator-эндпоинты открыть по HTTP. По умолчанию открыт только `/actuator/health`. Мы добавляем `/actuator/prometheus` (метрики) и `/actuator/info`.
- **endpoint.prometheus.enabled** — включает сам эндпоинт prometheus.
- **metrics.export.prometheus.enabled** — включает экспорт метрик в формат Prometheus.

После этого каждый сервис отдаёт свои метрики по адресу `http://сервис:порт/actuator/prometheus`.

#### 3. Открыт доступ к /actuator в Spring Security (все 7 сервисов)

**Файлы:** `services/*/.../**/WebSecurityConfig.java`

Все сервисы защищены Spring Security — без JWT-токена нельзя обращаться к API.
Но Prometheus не умеет передавать JWT-токены. Поэтому мы добавили строку:
```java
.antMatchers("/actuator/**").permitAll()
```

Она говорит Spring Security: "любой запрос на `/actuator/...` пропускай без авторизации".
Это безопасно, потому что actuator отдаёт только техническую информацию (метрики, health-статус), а не бизнес-данные.

#### 4. Добавлены кастомные метрики (4 сервиса)

Стандартные метрики (JVM memory, HTTP request count, thread pool) — это хорошо, но нам нужны ещё бизнес-метрики, специфичные для нашего приложения.

#### booking-service — QueueProducer.java
**Метрика:** `rabbitmq_messages_sent_total`

Каждый раз когда booking-service отправляет сообщение в RabbitMQ (например, "создано бронирование"), счётчик увеличивается на 1. Prometheus скрейпит этот счётчик и можно видеть на графике сколько сообщений отправлено.

#### booking-service — BookingServiceImplementation.java
**Метрика:** `bookings_total`

Считает сколько бронирований было создано. Каждый вызов метода `bookHotel()` увеличивает счётчик.

#### report-service — QueueConsumer.java
**Метрика:** `rabbitmq_messages_processed_total`

Обратная сторона: report-service получает сообщения из RabbitMQ и обрабатывает их. Этот счётчик показывает сколько сообщений обработано. Если `sent_total` растёт, а `processed_total` нет — значит очередь забилась или report-service лежит.

#### gateway-service — GatewayController.java
**Метрика:** `gateway_requests_total`

Считает все входящие запросы на gateway (через который идут все пользовательские запросы). По сути это счётчик "сколько раз пользователи что-то делали".

#### session-service — SessionController.java
**Метрика:** `auth_requests_total`

Считает запросы на авторизацию (метод `/api/v1/auth/authorize`). Показывает сколько раз пользователи логинились.

**Как это работает технически:**
- Создаётся объект `Counter` из библиотеки Micrometer
- При старте приложения (`@PostConstruct`) счётчик регистрируется в `MeterRegistry`
- В нужном методе вызывается `counter.increment()`
- Micrometer автоматически отдаёт значение счётчика через `/actuator/prometheus`  

Скриншоты изменений для сервиса booking-service  
- Количество отправленных сообщений в rabbitmq
Файл: `Statistics/QueueProducer.java`  
![booking-service](images/part1.2_booking-service_changes.png)  
- Количество бронирований
Файл: Service/BookingServiceImplementation.java  
![booking-service](images/part1.2_bs1.png)
![booking-service](images/part1.2_bs2.png)  
![booking-service](images/part1.2_bs3.png)  
![booking-service](images/part1.2_bs4.png)  

### 3. Добавить логи приложения с помощью Loki.
- Используется модель "Push через Promtail".  

#### Loki (порт 3100)
- Система сбора логов (аналог ELK/Elasticsearch, но легче). Хранит логи контейнеров и позволяет искать по ним в Grafana.

#### Promtail (mode: global — на каждой ноде)
Агент, который собирает логи Docker-контейнеров и отправляет их в Loki. Работает на каждой ноде кластера (mode: global), подключается к Docker socket чтобы видеть все контейнеры.

### loki-config.yml

Конфигурация Loki — хранилище логов:
- Слушает на порту 3100
- Хранит данные на файловой системе (chunks + index)
- Работает в single-node режиме (replication_factor: 1)

### promtail-config.yml

Конфигурация Promtail — агента сбора логов:
- Подключается к Docker через unix socket
- Автоматически находит все контейнеры (docker_sd_configs)
- Из Docker-меток извлекает имя контейнера и имя Swarm-сервиса — это позволяет фильтровать логи по сервису в Grafana
- Отправляет логи в Loki по адресу `http://loki:3100/loki/api/v1/push`  

### 4. Создать новый стек для Docker Swarm из сервисов с Prometheus Server, Loki, node_exporter, blackbox_exporter, cAdvisor. Проверить получение метрик на порту 9090 через браузер.  
Стек мониторинга: **Prometheus** (сбор метрик) + **Grafana** (графики) + **Loki** (логи)  
### Новые файлы инфраструктуры

### docker-compose.yml — стек приложения

**Файл:** `src/docker-compose.yml`
### monitoring-stack.yml — стек мониторинга

**Файл:** `src/monitoring-stack.yml`

Отдельный Docker Stack для всей инфраструктуры мониторинга. Деплоится командой `docker stack deploy -c monitoring-stack.yml monitoring`  
![bookin-service](images/part1.4.png)  

Включает:
#### Prometheus (порт 9090)
Центральный сборщик метрик. Каждые 15 секунд ходит по HTTP на все сервисы и забирает метрики (это называется "scraping"). Хранит их у себя и позволяет делать запросы на языке PromQL.

#### Grafana (порт 3000)
Веб-интерфейс для визуализации. Подключается к Prometheus и Loki как к источникам данных, рисует графики и дашборды. Логин: admin/admin.

#### Loki (порт 3100)
Система сбора логов (аналог ELK/Elasticsearch, но легче). Хранит логи контейнеров и позволяет искать по ним в Grafana.

#### Promtail (mode: global — на каждой ноде)
Агент, который собирает логи Docker-контейнеров и отправляет их в Loki. Работает на каждой ноде кластера (mode: global), подключается к Docker socket чтобы видеть все контейнеры.

#### Node Exporter (mode: global — на каждой ноде)
Экспортирует метрики самой машины (ноды): CPU, RAM, диск, сеть. Prometheus забирает эти метрики и мы видим состояние серверов.

#### cAdvisor (mode: global — на каждой ноде)
Container Advisor — экспортирует метрики Docker-контейнеров: сколько CPU и RAM использует каждый контейнер. Работает на каждой ноде.

#### Blackbox Exporter (порт 9115)
Проверяет доступность внешних ресурсов по HTTP. В нашем случае проверяет доступен ли google.com (просто как пример внешнего health-check).  

 **Проверяем работу prometheus через браузер:**   
![prometheus](images/part1.4prometheus.png)  

## Part 2. Визуализация  

### Задание  

### 1. Развернуть grafana как новый сервис в стеке мониторинга.  

Развернул grafana как новый сервис в стеке мониторинга.  
![grafana](images/part2.1grafana.png)  

2. Добавил в Grafana дашборд со следующими метриками:  
- количество нод;
- количество контейнеров;
- количество стеков;
- использование CPU по сервисам;
- использование CPU по ядрам и узлам;
- затраченная RAM;
- доступная и занятая память;
- количество CPU;
- доступность google.com;
- количество отправленных сообщений в rabbitmq;
- количество обработанных сообщений в rabbitmq;
- количество бронирований;
- количество полученных запросов на gateway;
- количество полученных запросов на авторизацию пользователей;
- логи приложения.  

![grafana_dashboard](images/part2grafana_dashbord1.png)  
![grafana_dashboard](images/part2grafana_dashbord2.png)  
## Part 3. Отслеживание критических событий  
### Задание  
### 1. Развернуть Alert Manager как новый сервис в стеке монтиторинга.  
Развернул Alert Manager как новый сервис в стеке мониторинга.  
![alert_manager](images/part3_allert.png)  

Настроил оповещения о критических событиях на почту и в телеграм.  
![mail](images/Part3.1_mail.png)  
![telegram](images/part3TG.png) 