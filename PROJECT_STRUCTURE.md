# Структура проекта Ticket Platform

## Обзор

Полная инфраструктура микросервисной платформы управления билетами, включающая:
- 5 микросервисов (auth, booking, payment, notification, nginx)
- Базы данных (PostgreSQL, Redis)
- Docker Compose для локальной разработки
- Docker Swarm конфигурация для production
- CI/CD пайплайны
- Скрипты автоматизации

## Структура директорий

```
Coursework/
│
├── auth-service/                  # Сервис аутентификации (Python/FastAPI)
│   ├── Dockerfile                 # Multi-stage build
│   ├── .dockerignore
│   ├── requirements.txt           # Python зависимости
│   ├── main.py                    # Основное приложение
│   └── config.py                  # Утилиты для чтения секретов
│
├── booking-service/               # Сервис бронирования (Python/FastAPI)
│   ├── Dockerfile                 # Multi-stage build
│   ├── .dockerignore
│   ├── requirements.txt           # Python зависимости
│   ├── main.py                    # Основное приложение
│   └── config.py                  # Утилиты для чтения секретов
│
├── payment-service/               # Сервис платежей (Node.js/Express)
│   ├── Dockerfile                 # Multi-stage build
│   ├── .dockerignore
│   ├── package.json               # Node.js зависимости
│   ├── server.js                  # Основное приложение
│   └── config.js                  # Утилиты для чтения секретов
│
├── notification-service/          # Сервис уведомлений (Node.js/Express)
│   ├── Dockerfile                 # Multi-stage build
│   ├── .dockerignore
│   ├── package.json               # Node.js зависимости
│   ├── server.js                  # Основное приложение
│   └── config.js                  # Утилиты для чтения секретов
│
├── nginx-proxy/                   # Nginx API Gateway
│   ├── Dockerfile                 # На базе nginx:alpine
│   └── nginx.conf                 # Конфигурация проксирования
│
├── .github/
│   └── workflows/
│       └── deploy.yml             # GitHub Actions CI/CD пайплайн
│
├── docker-compose.yml             # Конфигурация для локальной разработки
├── docker-stack.yml               # Конфигурация для Docker Swarm
├── deploy.sh                      # Скрипт автоматизации развертывания
├── env.example                    # Пример переменных окружения
│
├── README.md                      # Основная документация
├── DEPLOYMENT_GUIDE.md            # Подробное руководство по развертыванию
├── NETWORK_ARCHITECTURE.md        # Описание сетевой архитектуры
├── PROJECT_STRUCTURE.md           # Этот файл
│
└── .gitlab-ci.yml                 # GitLab CI/CD пайплайн
```

## Компоненты

### Микросервисы

1. **auth-service** (Python/FastAPI, порт 8000)
   - Аутентификация и авторизация
   - JWT токены
   - Интеграция с PostgreSQL и Redis

2. **booking-service** (Python/FastAPI, порт 8001)
   - Управление бронированием билетов
   - Зависит от auth-service
   - Интеграция с PostgreSQL

3. **payment-service** (Node.js/Express, порт 8002)
   - Обработка платежных транзакций
   - Global mode в Swarm (по одной реплике на ноду)

4. **notification-service** (Node.js/Express, порт 8003)
   - Отправка push-уведомлений
   - Заглушка для интеграции с FCM/APNs

5. **nginx-proxy** (Nginx, порты 80/443)
   - API Gateway
   - Обратный прокси
   - Load balancing

### Базы данных

1. **PostgreSQL 15** (порт 5432)
   - Основная база данных
   - Размещается на нодах с label `role=database`

2. **Redis 7** (порт 6379)
   - Кэширование
   - Очереди сообщений

### Конфигурационные файлы

1. **docker-compose.yml**
   - 3 изолированные сети (frontend, backend, database)
   - Health checks для всех сервисов
   - Volumes для персистентности данных
   - Переменные окружения из .env

2. **docker-stack.yml**
   - Docker Swarm конфигурация
   - Секреты для паролей и ключей
   - Конфигурации для nginx
   - Overlay сети
   - Правила размещения (placement constraints)
   - Политики перезапуска и обновления

3. **deploy.sh**
   - Автоматизация всех операций
   - Проверка окружения
   - Сборка образов
   - Управление секретами и конфигурациями
   - Деплой и масштабирование

### CI/CD

1. **GitHub Actions** (`.github/workflows/deploy.yml`)
   - Build образов с кэшированием
   - Тестирование
   - Security scanning (Trivy)
   - Push в Registry
   - Автоматический деплой на production

2. **GitLab CI** (`.gitlab-ci.yml`)
   - Аналогичный пайплайн
   - Интеграция с GitLab Container Registry

## Сети

1. **frontend_network** (bridge/overlay)
   - nginx-proxy
   - Внешний доступ

2. **backend_network** (bridge/overlay)
   - Все микросервисы
   - Redis
   - Межсервисное взаимодействие

3. **database_network** (bridge/overlay, internal в Swarm)
   - PostgreSQL
   - auth-service (для доступа к БД)
   - booking-service (для доступа к БД)
   - Изоляция БД

## Особенности реализации

### Multi-stage builds
- Все Dockerfiles используют multi-stage сборку для уменьшения размера образов
- Python сервисы: builder stage для установки зависимостей, production stage для runtime
- Node.js сервисы: builder для всех зависимостей, production только для production зависимостей

### Безопасность
- Docker Secrets для паролей и ключей
- Изоляция сетей
- Non-root пользователи в Node.js контейнерах
- Health checks для всех сервисов

### Масштабируемость
- Минимум 2 реплики для auth и booking сервисов
- Global mode для payment-service
- Настроенные политики обновления и отката

### Мониторинг
- Health checks на всех сервисах
- Логирование через docker service logs
- Статистика ресурсов через docker stats

## Быстрые команды

```bash
# Локальная разработка
./deploy.sh build && ./deploy.sh up

# Production деплой
./deploy.sh deploy

# Масштабирование
./deploy.sh scale booking-service 5

# Просмотр логов
./deploy.sh logs auth-service

# Откат
./deploy.sh rollback booking-service
```

## Требования

- Docker 20.10+
- Docker Compose 2.0+
- Git
- 4GB+ RAM
- 2+ CPU cores

## Лицензия

MIT License

