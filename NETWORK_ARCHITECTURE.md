# Сетевая архитектура Ticket Platform

## Обзор

Платформа использует сегментированную сетевую архитектуру с тремя изолированными сетями для обеспечения безопасности и изоляции трафика.

## Сети

### 1. frontend_network
- **Тип**: `bridge` (локально) / `overlay` (Swarm)
- **Назначение**: Внешний доступ и API Gateway
- **Сервисы**: 
  - `nginx-proxy` (API Gateway)

**Описание**: Эта сеть обрабатывает весь входящий трафик от клиентов. Nginx проксирует запросы к внутренним сервисам через backend_network.

### 2. backend_network
- **Тип**: `bridge` (локально) / `overlay` (Swarm)
- **Назначение**: Внутреннее взаимодействие микросервисов
- **Сервисы**:
  - `nginx-proxy`
  - `auth-service`
  - `booking-service`
  - `payment-service`
  - `notification-service`
  - `redis`

**Описание**: Сеть для межсервисного взаимодействия. Все микросервисы общаются друг с другом через эту сеть. Redis доступен здесь для кэширования и очередей.

### 3. database_network
- **Тип**: `bridge` (локально) / `overlay` (Swarm, internal: true)
- **Назначение**: Изоляция трафика базы данных
- **Сервисы**:
  - `postgres`
  - `auth-service` (только для подключения к БД)
  - `booking-service` (только для подключения к БД)
  - `redis`

**Описание**: Изолированная сеть для баз данных. В Docker Swarm эта сеть помечена как `internal: true`, что означает, что к ней нет доступа извне кластера. Только сервисы, которым нужен доступ к БД, подключены к этой сети.

## Схема подключения

```
┌─────────────────────────────────────────────────────────────┐
│                      frontend_network                        │
│  ┌──────────────┐                                           │
│  │ nginx-proxy  │                                           │
│  └──────┬───────┘                                           │
└─────────┼───────────────────────────────────────────────────┘
          │
          │ HTTP/HTTPS requests
          │
┌─────────┼───────────────────────────────────────────────────┐
│         │            backend_network                         │
│         │                                                    │
│  ┌──────▼──────┐  ┌──────────────┐  ┌──────────────┐      │
│  │nginx-proxy  │  │auth-service  │  │booking-svc   │      │
│  └─────────────┘  └──────┬───────┘  └──────┬───────┘      │
│                          │                  │               │
│  ┌──────────────┐  ┌─────▼──────┐  ┌───────▼──────┐      │
│  │payment-svc   │  │notification│  │    redis     │      │
│  └──────────────┘  └────────────┘  └──────────────┘      │
│                                                             │
└───────────────┬──────────────────────┬─────────────────────┘
                │                      │
                │ DB connections       │ DB connections
                │                      │
┌───────────────▼──────────────────────▼─────────────────────┐
│                  database_network (internal)                │
│                                                             │
│  ┌──────────────┐  ┌──────────────┐                       │
│  │auth-service  │  │booking-svc   │                       │
│  └──────┬───────┘  └──────┬───────┘                       │
│         │                 │                                │
│         └────────┬────────┘                                │
│                  │                                         │
│         ┌────────▼────────┐                               │
│         │    postgres     │                               │
│         └─────────────────┘                               │
│                                                             │
│         ┌──────────────┐                                  │
│         │    redis     │                                  │
│         └──────────────┘                                  │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## Docker DNS разрешение

Docker предоставляет встроенный DNS-сервер, который автоматически разрешает имена сервисов/контейнеров в IP-адреса внутри одной сети.

### Примеры разрешения имен:

1. **Внутри backend_network:**
   - `auth-service` → IP адрес контейнера auth-service
   - `booking-service` → IP адрес контейнера booking-service
   - `redis` → IP адрес контейнера Redis

2. **Внутри database_network:**
   - `postgres` → IP адрес контейнера PostgreSQL
   - `auth-service` → IP адрес того же контейнера auth-service (другой IP, т.к. другая сеть)

3. **Кросс-сетевое взаимодействие:**
   - Сервисы из разных сетей **НЕ МОГУТ** общаться напрямую по имени
   - Сервис должен быть подключен к нужной сети, чтобы получить доступ

### Пример конфигурации в docker-compose.yml:

```yaml
services:
  auth-service:
    networks:
      - backend_network      # Для связи с другими сервисами
      - database_network     # Для связи с PostgreSQL
    
  nginx-proxy:
    networks:
      - frontend_network     # Для внешнего доступа
      - backend_network      # Для связи с микросервисами
      # НЕ подключен к database_network - нет прямого доступа к БД
```

## Переменные окружения для подключения

### Пример .env файла:

```bash
# Database Configuration
POSTGRES_USER=ticket_user
POSTGRES_PASSWORD=ticket_password
POSTGRES_DB=ticket_db

# Service URLs (используют Docker DNS)
AUTH_DB_HOST=postgres          # Разрешается через database_network
BOOKING_DB_HOST=postgres       # Разрешается через database_network
REDIS_URL=redis://redis:6379/0 # Разрешается через backend_network
AUTH_SERVICE_URL=http://auth-service:8000  # Разрешается через backend_network
```

### Объяснение:

- `AUTH_DB_HOST=postgres` - Docker DNS автоматически разрешит `postgres` в IP-адрес контейнера PostgreSQL внутри `database_network`
- `REDIS_URL=redis://redis:6379/0` - Docker DNS разрешит `redis` в IP-адрес контейнера Redis внутри `backend_network`
- `AUTH_SERVICE_URL=http://auth-service:8000` - Docker DNS разрешит `auth-service` в IP-адрес контейнера auth-service внутри `backend_network`

## Безопасность

1. **Изоляция БД**: `database_network` помечена как `internal: true` в Swarm, что предотвращает доступ извне кластера
2. **Принцип наименьших привилегий**: Каждый сервис подключен только к тем сетям, которые ему нужны
3. **Сегментация трафика**: Разделение фронтенда, бэкенда и БД обеспечивает дополнительный уровень безопасности

## Мониторинг сети

### Проверка подключения к сетям:

```bash
# Список всех сетей
docker network ls

# Детальная информация о сети
docker network inspect ticket_backend_network

# Проверка DNS разрешения из контейнера
docker exec -it ticket-auth-service ping postgres
docker exec -it ticket-auth-service nslookup redis
```

### Проверка доступности сервисов:

```bash
# Из контейнера auth-service проверить доступность postgres
docker exec -it ticket-auth-service curl -v postgres:5432

# Из контейнера nginx-proxy проверить доступность auth-service
docker exec -it ticket-nginx-proxy curl -v http://auth-service:8000/health
```

## Best Practices

1. **Используйте DNS имена вместо IP-адресов** - Docker автоматически управляет IP-адресами
2. **Минимизируйте количество сетей** - подключайте сервисы только к необходимым сетям
3. **Изолируйте критичные данные** - используйте internal сети для БД
4. **Документируйте зависимости** - явно указывайте, какие сервисы к каким сетям подключены

