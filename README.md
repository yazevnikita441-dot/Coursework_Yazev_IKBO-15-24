# Ticket Platform - Микросервисная платформа управления билетами

Полнофункциональная микросервисная платформа для управления билетами на транспорт (железнодорожный/автобусный) с использованием Docker, Docker Compose, Docker Swarm и CI/CD.

## Архитектура

Платформа состоит из следующих микросервисов:

- **auth-service** (Python/FastAPI) - Аутентификация и авторизация пользователей
- **booking-service** (Python/FastAPI) - Управление бронированием билетов
- **payment-service** (Node.js/Express) - Обработка платежных транзакций
- **notification-service** (Node.js/Express) - Отправка push-уведомлений
- **nginx-proxy** (Nginx) - API Gateway и обратный прокси
- **PostgreSQL** - Основная база данных
- **Redis** - Кэш и очереди сообщений

## Сетевая архитектура

Платформа использует три изолированные сети:

1. **frontend_network** (bridge/overlay) - для nginx и внешнего доступа
2. **backend_network** (bridge/overlay) - для внутреннего взаимодействия микросервисов
3. **database_network** (bridge/overlay) - для изоляции трафика БД (internal в Swarm)

### Разрешение DNS в Docker

Docker предоставляет встроенный DNS-сервер, который автоматически разрешает имена контейнеров/сервисов в IP-адреса внутри одной сети. Например:
- `auth-service` разрешается в IP-адрес контейнера auth-service
- `postgres` разрешается в IP-адрес контейнера PostgreSQL
- Сервисы в разных сетях не могут общаться напрямую, что обеспечивает изоляцию

## Быстрый старт

### Локальная разработка (Docker Compose)

1. **Клонируйте репозиторий:**
   ```bash
   git clone <repository-url>
   cd Coursework
   ```

2. **Создайте файл `.env` из примера:**
   ```bash
   cp env.example .env
   # Отредактируйте .env файл с вашими настройками
   ```

3. **Соберите и запустите сервисы:**
   ```bash
   chmod +x deploy.sh
   ./deploy.sh build  # Собрать образы
   ./deploy.sh up     # Запустить все сервисы
   ```

   Или используйте docker-compose напрямую:
   ```bash
   docker-compose up -d
   ```

4. **Проверьте статус:**
   ```bash
   docker-compose ps
   docker-compose logs -f
   ```

5. **Остановите сервисы:**
   ```bash
   ./deploy.sh down
   # или
   docker-compose down
   ```

### Production развертывание (Docker Swarm)

1. **Подготовка окружения:**
   ```bash
   # Создайте файл .env с production значениями
   cp env.example .env
   # Отредактируйте .env файл
   ```

2. **Инициализация Swarm и деплой:**
   ```bash
   ./deploy.sh deploy
   ```

   Скрипт автоматически выполнит:
   - Проверку установки Docker
   - Инициализацию Docker Swarm (если не инициализирован)
   - Создание секретов (пароли, JWT ключи)
   - Создание конфигураций (nginx.conf)
   - Метки для нод (role=database)
   - Деплой стека

3. **Ручная настройка (если нужно):**
   ```bash
   # Инициализация Swarm
   ./deploy.sh swarm-init
   
   # Создание секретов
   ./deploy.sh secrets
   
   # Создание конфигураций
   ./deploy.sh configs
   
   # Метки нод
   docker node update --label-add role=database <node-id>
   
   # Деплой стека
   docker stack deploy -c docker-stack.yml ticket_platform
   ```

## Управление развертыванием

### Проверка статуса

```bash
./deploy.sh status
# или
docker service ls
```

### Просмотр логов

```bash
./deploy.sh logs auth-service
# или
docker service logs ticket_platform_auth-service
docker service logs -f ticket_platform_auth-service  # с follow
```

### Масштабирование сервисов

```bash
# Масштабировать booking-service до 5 реплик
./deploy.sh scale booking-service 5
# или
docker service scale ticket_platform_booking-service=5
```

### Откат обновления

```bash
# Откатить booking-service к предыдущей версии
./deploy.sh rollback booking-service
# или
docker service update --rollback ticket_platform_booking-service
```

### Обновление сервиса

```bash
# Обновить образ и применить изменения
docker service update --image registry.example.com/auth-service:new-tag ticket_platform_auth-service
```

## Конфигурация Swarm

### Создание секретов вручную

```bash
# PostgreSQL пользователь
echo "ticket_user" | docker secret create postgres_user -

# PostgreSQL пароль
echo "secure_password" | docker secret create postgres_password -

# Redis пароль
echo "secure_redis_password" | docker secret create redis_password -

# JWT секрет
echo "your-jwt-secret-key-min-32-chars" | docker secret create jwt_secret -
```

### Создание конфигураций

```bash
# Nginx конфигурация
docker config create nginx_config ./nginx-proxy/nginx.conf
```

### Метки нод

```bash
# Назначить метку для ноды с БД
docker node update --label-add role=database <node-id>

# Проверить метки
docker node inspect <node-id> | grep -A 10 Labels
```

## CI/CD пайплайн

### GitHub Actions

Пайплайн автоматически:
1. **Build** - Собирает Docker-образы с кэшированием
2. **Test** - Запускает юнит-тесты
3. **Security Scan** - Сканирует образы на уязвимости (Trivy)
4. **Push** - Публикует образы в Docker Registry
5. **Deploy** - Деплоит на production кластер (при пуше в main)

### GitLab CI

Аналогичный пайплайн доступен в `.gitlab-ci.yml` с интеграцией GitLab Container Registry.

### Необходимые переменные окружения

#### GitHub Actions Secrets:
- `DOCKER_REGISTRY` - URL Docker Registry
- `DOCKER_REGISTRY_USER` - Имя пользователя Registry
- `DOCKER_REGISTRY_PASSWORD` - Пароль Registry
- `SWARM_MANAGER_IP` - IP адрес Swarm manager ноды
- `SWARM_MANAGER_USER` - Пользователь для SSH
- `SWARM_SSH_KEY` - Приватный SSH ключ для доступа к manager

#### GitLab CI Variables:
- `CI_REGISTRY` - GitLab Container Registry (автоматически)
- `CI_REGISTRY_USER` - Пользователь Registry (автоматически)
- `CI_REGISTRY_PASSWORD` - Пароль Registry (автоматически)
- `SWARM_MANAGER_IP` - IP адрес Swarm manager
- `SWARM_MANAGER_USER` - Пользователь для SSH
- `SWARM_SSH_KEY` - Приватный SSH ключ

## Структура проекта

```
.
├── auth-service/          # Сервис аутентификации
│   ├── Dockerfile
│   ├── requirements.txt
│   └── main.py
├── booking-service/       # Сервис бронирования
│   ├── Dockerfile
│   ├── requirements.txt
│   └── main.py
├── payment-service/       # Сервис платежей
│   ├── Dockerfile
│   ├── package.json
│   └── server.js
├── notification-service/  # Сервис уведомлений
│   ├── Dockerfile
│   ├── package.json
│   └── server.js
├── nginx-proxy/           # Nginx API Gateway
│   ├── Dockerfile
│   └── nginx.conf
├── docker-compose.yml     # Для локальной разработки
├── docker-stack.yml       # Для Docker Swarm
├── deploy.sh              # Скрипт развертывания
├── env.example            # Пример переменных окружения
├── .github/
│   └── workflows/
│       └── deploy.yml     # GitHub Actions пайплайн
├── .gitlab-ci.yml         # GitLab CI пайплайн
└── README.md
```

## API Endpoints

Через nginx-proxy (порт 80):

- `GET /api/auth/health` - Health check auth-service
- `POST /api/auth/login` - Вход пользователя
- `POST /api/auth/register` - Регистрация
- `GET /api/auth/validate` - Валидация токена

- `GET /api/booking/health` - Health check booking-service
- `POST /api/booking/bookings` - Создать бронирование
- `GET /api/booking/bookings/{id}` - Получить бронирование
- `DELETE /api/booking/bookings/{id}` - Отменить бронирование

- `POST /api/payment/payments/process` - Обработать платеж
- `GET /api/payment/payments/{id}` - Статус платежа

- `POST /api/notification/notifications/send` - Отправить уведомление

## Health Checks

Все сервисы имеют встроенные health checks:
- Проверка доступности каждые 30 секунд
- Таймаут 10 секунд
- Период запуска 40 секунд
- 3 попытки перед помечением как unhealthy

Проверить статус:
```bash
docker service ps ticket_platform_auth-service
docker inspect --format='{{.State.Health.Status}}' <container-id>
```

## Безопасность

- Использование Docker Secrets для хранения паролей и ключей
- Изоляция сетей (database_network internal в Swarm)
- Multi-stage builds для уменьшения размера образов
- Non-root пользователи в Node.js сервисах
- Сканирование безопасности образов в CI/CD

## Мониторинг и логи

### Просмотр логов всех сервисов
```bash
docker service logs ticket_platform_nginx-proxy
docker service logs ticket_platform_auth-service
docker service logs ticket_platform_booking-service
```

### Следить за логами в реальном времени
```bash
docker service logs -f ticket_platform_nginx-proxy
```

### Статистика ресурсов
```bash
docker stats
docker service ps ticket_platform_nginx-proxy --no-trunc
```

## Troubleshooting

### Проблемы с сетью

```bash
# Проверить сети
docker network ls
docker network inspect ticket_backend_network

# Проверить DNS разрешение
docker exec -it ticket-auth-service ping postgres
```

### Проблемы с секретами

```bash
# Список секретов
docker secret ls

# Проверить содержимое секрета (только на ноде с сервисом)
docker exec <container-id> cat /run/secrets/postgres_password
```

### Перезапуск сервиса

```bash
docker service update --force ticket_platform_auth-service
```

### Удаление стека

```bash
docker stack rm ticket_platform
```

## Лицензия

MIT License

## Автор

DevOps Engineer

#   C@A>20O  @01>B0_ /752_ - 1 5 - 2 4  
 