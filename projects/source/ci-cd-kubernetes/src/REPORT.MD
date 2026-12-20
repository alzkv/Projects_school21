# DO13. Непрерывные интеграция и доставка

## Part 1. Настройка CI и CD

### 1. Рабочий репозиторий

Рабочий репозиторий был клонирован из GitLab. Для разработки создана ветка
`develop`, а настройка pipeline выполнялась в ветке `feature_ci_pipeline`.

![Рабочий репозиторий](screenshots/01working_repository.png)

### 2. Доступ к Kubernetes

Настроен доступ к удалённому Kubernetes-кластеру через отдельный kubeconfig.
Команда `kubectl get nodes -o wide` подтвердила доступность manager- и
worker-узлов кластера.

![Узлы Kubernetes](screenshots/02Kubernetes.png)

### 3. Namespace для GitLab Runner

Для изоляции ресурсов GitLab Runner создан namespace `gitlab-runner`. Проверка
показала, что namespace существует и находится в состоянии `Active`.

![Namespace GitLab Runner](screenshots/03_namespace_for_runner.png)

### 4. Установка GitLab Runner

GitLab Runner установлен в namespace `gitlab-runner` с помощью официального
Helm-чарта. Deployment успешно развёрнут, pod раннера находится в состоянии
`Running` и принимает задания GitLab CI/CD.

![Установка GitLab Runner](screenshots/04_helm.png)

### 5. Secret с runner token

Регистрационный токен раннера сохранён в Kubernetes Secret
`gitlab-runner-secret`. Secret подключён к Helm-релизу, при этом значение токена
не выводится в отчёте.

![Secret с токеном](screenshots/05_secret.png)

### 6. Конфигурация и регистрация runner

Runner настроен на использование Kubernetes executor. Для job-, helper- и
service-контейнеров заданы ограничения CPU и памяти, а также базовый Docker-образ.
Конфигурация применяется через Helm values и `config.toml` раннера.

![Конфигурация runner](screenshots/06_config.png)

### 7. Pipeline

Разработан pipeline из трёх этапов:

- `build` собирает все Maven-сервисы в ветках с префиксом `feature_`;
- `test:unit` запускает модульные тесты;
- `test:functional` временно разворачивает приложение в Kubernetes и запускает
  Postman-тесты через Newman;
- `staging` запускается вручную только в pipeline Git-тега.

Сборка, модульные и функциональные тесты успешно выполнены в feature-ветке.

![Feature pipeline](screenshots/07.1_feature.png)

Для staging создан и отправлен тег `v0.1.0`, после чего вручную запущен job
`staging`. Приложение развёрнуто Helm-релизом `hotel-staging` в namespace
`staging`.

![Staging pipeline](screenshots/07.2_staging.png)

Команды `helm list`, `kubectl get all` и HTTP-запрос к gateway подтвердили, что
все pod готовы, Helm-релиз имеет статус `deployed`, а API возвращает `HTTP 200`
со списком отелей.

![Проверка staging](screenshots/07.3_staging_check.png)

### 8. Приватные ключи сервисов

Использовал Kubernetes Secret `app-secrets` для передачи приватного и публичного
ключей сервисам для авторизации через файлы `application.properties` в
директориях исходного кода сервисов. В конфигурации используются переменные
`PRIVATE_KEY` и `PUBLIC_KEY`, а значения ключей не хранятся в исходном коде.

![Ключи в Kubernetes Secret](screenshots/08_private_public_keys.png)

### 9. Изменение зависимости

В `pom.xml` сервиса `gateway-service` добавлена Maven-зависимость
`org.apache.commons:commons-lang3`. Метод `StringUtils.isNotBlank()` используется
в `GatewayController` для проверки заголовка авторизации. Изменение зафиксировано
отдельным коммитом `8f8c870` (`feat: use Apache Commons Lang in gateway service`).

![Новая Maven-зависимость](screenshots/09new_dependency.png)

## Итог

GitLab Runner зарегистрирован в Kubernetes, feature pipeline успешно собирает и
тестирует приложение, а ручной tag pipeline разворачивает рабочее staging-
окружение через Helm.
