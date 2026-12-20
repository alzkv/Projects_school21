# Микросервисы в Docker Swarm

Проект по контейнеризации и распределённому запуску гостиничного приложения, состоящего из нескольких backend-сервисов.

## Задача

Развернуть микросервисное приложение в Docker Swarm с базой данных, брокером сообщений, reverse proxy и горизонтальным масштабированием сервисов.

## Что сделано

- описал запуск сервисов через Docker Compose и Docker Stack;
- настроил overlay-сеть для взаимодействия контейнеров;
- подключил PostgreSQL и RabbitMQ;
- настроил healthcheck базы данных и зависимости сервисов;
- добавил по две реплики для ключевых микросервисов;
- вынес внешний доступ через Nginx и настроил маршрутизацию к gateway;
- подготовил Vagrant и shell-скрипты для создания manager/worker-узлов;
- проверил API функциональными тестами Postman.

## Архитектура

В состав стенда входят `session`, `hotel`, `booking`, `payment`, `loyalty`, `report`, `gateway`, PostgreSQL, RabbitMQ и Nginx. Асинхронные события между сервисами передаются через RabbitMQ.

## Стек

`Docker` · `Docker Swarm` · `Docker Compose` · `PostgreSQL` · `RabbitMQ` · `Nginx` · `Vagrant` · `Bash` · `Postman`
