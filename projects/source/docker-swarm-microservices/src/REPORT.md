
## Part 1. Запуск нескольких Docker-контейнеров с использованием Docker Compose
### Задание 
#### 1. Напиши Dockerfile для каждого отдельного микросервиса. Необходимые зависимости описаны в материалах. В отчете отобрази размер собранных образов любого сервиса различными способами.  
- Написал докерфайлы для перых двух микросервисов: база данных postgres и очередь сообщений rabbitmq. Произвел сборку и запуск образов. Получил необходимую для отчета информацию о размерах образов:
![размер образа](images/part1.1.png)  

#### Сборка внутри Docker 
##### 2. Session service — сервис, управляющий сессиями пользователей.  
- Написал Dockerfile для микросервиса управляющего сессиями пользователей.
Для сборки Docker image необходимо провести манипуляции с maven wrapper. 
###### Скачиваем maven-wrapper.jar
`wget -P .mvn/wrapper/ https://repo.maven.apache.org/maven2/io/takari/maven-wrapper/0.5.6/maven-wrapper-0.5.6.jar`

###### Удаляем LFS ссылку
`rm .mvn/wrapper/maven-wrapper.jar`

###### Копируем скачанный jar под правильным именем
`cp .mvn/wrapper/maven-wrapper-0.5.6.jar .mvn/wrapper/maven-wrapper.jar`

###### Проверяем
`file .mvn/wrapper/maven-wrapper.jar`

###### Пробуем собрать
`docker build -t session-service .`  
* Запускаем контейнер  
`docker run -d --name test-session \`
  `-e POSTGRES_HOST=host.docker.internal \`
  `-e POSTGRES_PORT=5432 \`
  `-e POSTGRES_USER=postgres \`
  `-e POSTGRES_PASSWORD=postgres \`
  `-e POSTGRES_DB=users_db \`
  `-p 8081:8080 \`
  `--add-host=host.docker.internal:host-gateway \`
  `session-service`  
  Получил необходимую для отчета информацию о размере образа:  
  ![размер образа session service](images/part1.3.png)  
  
###### 3. Hotel service — сервис, управляющий сущностью отелей.  
- Написал Dockerfile для микросервиса управляющего сущностью отелей.  
Получил необходимую для отчета информацию о размере образа:  
  ![размер образа hotel service](images/part1.4.png)  

###### 4. Payment service — сервис, управляющий оплатой.  
- Написал Dockerfile для микросервиса управляющего оплатой.  
Получил необходимую для отчета информацию о размере образа:  
  ![размер образа payment service](images/part1.5.png)  

###### 5. Loyalty service — сервис, управляющий программой лояльности.  
- Написал Dockerfile для микросервиса управляющего программой лояльности.  
Получил необходимую для отчета информацию о размере образа:  
  ![размер образа payment service](images/part1.6.png)  

###### 6. Report service — сервис, осуществляющий сбор статистики.  
- Написал Dockerfile для микросервиса осуществляющего сбор статистики.  
Получил необходимую для отчета информацию о размере образа:  
  ![размер образа payment service](images/part1.7.png)  

###### 7. Booking service — сервис, управляющий резервированием.
- Написал Dockerfile для микросервиса осуществляющего бронирование.  
Получил необходимую для отчета информацию о размере образа:  
  ![размер образа payment service](images/part1.8.png)  

###### 8. Gateway service — фасад для взаимодействия с остальными микросервисами.
- Написал Dockerfile для микросервиса осуществляющего взаимодействие с остальными сервисами.  
Получил необходимую для отчета информацию о размере образа:  
  ![размер образа payment service](images/part1.9.png)    


#### 2. Напиши Docker Compose файл, который осуществляет корректное взаимодействие сервисов. Пробрось порты для доступа к gateway service и session service из локальной машины. Помощь по Docker Compose ты найдешь в материалах.  
- Написал Docker Compose файл, который осуществляет корректное взаимодействие сервисов.
- пробросил порты для доступа к gateway service и session service из локальной машины.
![порты](images/ports.png)  

#### 3. Собери и разверни веб-сервис с помощью написанного Docker Compose файла на локальной машине.   
- Проблема: Образы openjdk:8-jdk-alpine больше не доступны в Docker Hub
- Решение: Заменил на официальные образы Eclipse Temurin в dockerfile
`FROM eclipse-temurin:8-jdk-alpine AS builder`
`FROM eclipse-temurin:8-jre-alpine`
- Успешно развернул веб сервис 
![запуск компоуз](images/part1-3.png)  

#### 4. Прогони заготовленные тесты через postman и удостоверься, что все они проходят успешно. Инструкцию по запуску тестов можно найти в материалах. В отчете отобрази результаты тестирования.  
- Установил Newman на виртуальной машине
- Newman позволяет автоматизировать тестирование API через командную строку
- Процесс установки
- Установка Node.js и npm  
`sudo apt update`
`sudo apt install -y nodejs npm`

- Установка Newman глобально  
`sudo npm install -g newman`

- Проверка установки  
`newman --version`
* Результаты тестирования:  
![запуск тестов](images/part1-4.png). 
## Part 2. Создание виртуальных машин.
### Задание.
#### 1. Установи и инициализируй Vagrant в корне проекта. Напиши Vagrantfile для одной виртуальной машины. Перенеси исходный код веб-сервиса в рабочую директорию виртуальной машины.
- Написал `Vagrantfile` в корне проекта (`DO7_Docker_Compose.ID_1219717-1/Vagrantfile`).
- Настроил synced folder: `./src` -> `/vagrant`, чтобы исходный код веб-сервиса (docker-compose.yml, nginx-swarm.conf, services/) был доступен внутри VM.
- Подключился по ssh к виртуальной машине, используя команду `ls` убедился, что исходный код веб сервиса встал в рабочую директорию виртуальной машины.
![миграция](images/part2.1.png)
#### 2. Останови и уничтожь виртуальную машину.
![удаление VM](images/part2.2.png)

## Part 3. Создание простейшего Docker Swarm.
### Задание.
#### 1. Модифицируй Vagrantfile для создания трех машин: manager01, worker01, worker02. Напиши shell-скрипты для установки Docker внутрь машин, инициализации и подключения к Docker Swarm.
- Модифицировал `Vagrantfile` для создания 3 виртуальных машин:
  - `manager01` (192.168.56.10, 4096MB, 2 CPU) — Swarm manager
  - `worker01` (192.168.56.11, 2048MB, 2 CPU) — Swarm worker
  - `worker02` (192.168.56.12, 2048MB, 2 CPU) — Swarm worker
- Написал shell-скрипты:
  - `provision-manager.sh` — установка Docker CE, инициализация Swarm (`docker swarm init`), сохранение worker token, деплой стека сервисов и Portainer.
  - `provision-worker.sh` — установка Docker CE на worker нодах.
  - `join-swarm.sh` — ожидание worker token и присоединение к Swarm кластеру (`docker swarm join`).
- Vagrant поднимает VM последовательно: сначала manager01 (инициализирует Swarm), затем worker01 и worker02 (присоединяются к кластеру).
![поднятие VM с помощью vagrant](images/part3.1.png)

#### 2. Загрузи собранные образы на Docker Hub и модифицируй Docker Compose файл для подгрузки расположенных на Docker Hub образов.
- Загрузил все образы микросервисов на Docker Hub (`alvl92/src_*-service:latest`).
- В `docker-compose.yml` все сервисы используют образы с DockerHub.
- Для postgres используется образ `alvl92/src_database-service:latest`, который содержит `init.sql` внутри образа — это решает проблему bind mount в Swarm.
- Gateway и session сервисы не имеют проброшенных портов — они доступны только через nginx proxy.

#### 3. Подними виртуальные машины и перенеси на менеджер Docker Compose файл. Запусти стек сервисов, используя написанный Docker Compose файл.
- Docker Compose файл доступен на менеджере через synced folder (`/vagrant/docker-compose.yml`).
- Стек сервисов запускается автоматически при provisioning manager01 командой:
  `docker stack deploy -c /vagrant/docker-compose.yml hotel`
- Nginx конфигурация передается через docker config (секция `configs` в docker-compose.yml), что корректно работает в Swarm.

#### 4. Настрой прокси на базе nginx для доступа к gateway service и session service по оверлейной сети. Сами gateway service и session service сделай недоступными напрямую.
- Добавил nginx-proxy как сервис в docker-compose.yml (порт 80, constraint: manager).
- nginx проксирует запросы:
  - `/api/v1/gateway/` -> `hotel_gateway:8087` (gateway service)
  - `/api/v1/auth/` -> `hotel_session:8081` (session service)
- Имена `hotel_gateway` и `hotel_session` соответствуют формату `<stack_name>_<service_name>` при деплое стека с именем `hotel`.
- Gateway и session не имеют проброшенных портов — доступны только через overlay сеть.
![работа nginx](images/part3.4.png)

#### 5. Прогони заготовленные тесты через Postman и удостоверься, что все они проходят успешно. В отчете отобрази результаты тестирования.
- Запустил тесты через Newman, направляя запросы через nginx proxy (порт 80).
![postman tests](images/part3.5.png)

#### 6. Используя команды Docker, отобрази в отчете распределение контейнеров по узлам.
- `docker node ls` — показывает все узлы кластера (manager01, worker01, worker02).
- `docker service ls` — показывает все сервисы стека hotel.
- `docker service ps <service>` — показывает распределение конкретного сервиса по нодам.
- `docker network ls` — показывает overlay сети Swarm.
![](images/part3.6.png)

#### 7. Установи отдельным стеком Portainer внутри кластера. В отчете отобрази визуализацию распределения задач по узлам с помощью Portainer.
- Portainer установлен отдельным стеком (`portainer-stack.yml`):
  - `portainer/agent` — запущен в mode: global (на каждой ноде кластера).
  - `portainer/portainer-ce` — веб-интерфейс на порту 9000 (constraint: manager).
- Деплой: `docker stack deploy -c /vagrant/portainer-stack.yml portainer`
- Portainer доступен по адресу `http://192.168.56.10:9000`.

Результат:
![](images/part3.7.png)