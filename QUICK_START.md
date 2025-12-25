# 🚀 Быстрый запуск курсовой работы

## ✅ Проверка файлов проекта

Все файлы проверены и готовы к запуску:
- ✅ Docker Compose конфигурация (`docker-compose.yml`)
- ✅ Docker Stack конфигурация (`docker-stack.yml`)
- ✅ Все Dockerfile'ы сервисов
- ✅ Python сервисы (auth-service, booking-service)
- ✅ Node.js сервисы (payment-service, notification-service)
- ✅ Nginx прокси конфигурация
- ✅ Скрипт развертывания (`deploy.sh`)

## 📋 Вариант 1: Локальный запуск (для демонстрации)

### Шаг 1: Подготовка

```bash
# Перейти в директорию проекта
cd c:\Users\yazev\PycharmProjects\Coursework

# Создать файл .env из примера (если еще не создан)
copy env.example .env
```

### Шаг 2: Запуск через Docker Compose

```bash
# Вариант А: Использовать скрипт deploy.sh
chmod +x deploy.sh
./deploy.sh build    # Собрать все образы
./deploy.sh up       # Запустить все сервисы

# Вариант Б: Использовать docker-compose напрямую
docker-compose up -d --build
```

### Шаг 3: Проверка работы

```bash
# Проверить статус всех контейнеров
docker-compose ps

# Посмотреть логи
docker-compose logs -f

# Проверить health checks
curl http://localhost/health
curl http://localhost/api/auth/health
curl http://localhost/api/booking/health
```

### Шаг 4: Тестирование API

Откройте браузер или используйте curl:

```bash
# Главная страница API Gateway
curl http://localhost/

# Health check auth-service
curl http://localhost/api/auth/health

# Health check booking-service
curl http://localhost/api/booking/health

# Health check payment-service
curl http://localhost/api/payment/health

# Health check notification-service
curl http://localhost/api/notification/health
```

### Шаг 5: Остановка

```bash
# Остановить все сервисы
docker-compose down

# Или через скрипт
./deploy.sh down
```

## 📋 Вариант 2: Docker Swarm (для демонстрации кластеризации)

### Шаг 1: Инициализация Swarm

```bash
# Инициализировать Docker Swarm (если еще не инициализирован)
docker swarm init

# Или использовать скрипт
./deploy.sh swarm-init
```

### Шаг 2: Создание секретов и конфигураций

```bash
# Создать секреты
./deploy.sh secrets

# Создать конфигурации
./deploy.sh configs
```

Или вручную:

```bash
# Создать секреты
echo "ticket_user" | docker secret create postgres_user -
echo "ticket_password" | docker secret create postgres_password -
echo "redis_password" | docker secret create redis_password -
echo "your-jwt-secret-key-min-32-characters" | docker secret create jwt_secret -

# Создать конфигурацию nginx
docker config create nginx_config ./nginx-proxy/nginx.conf
```

### Шаг 3: Развертывание стека

```bash
# Полный деплой (автоматически выполнит все шаги)
./deploy.sh deploy

# Или вручную
export DOCKER_REGISTRY=localhost:5000
export VERSION=latest
docker stack deploy -c docker-stack.yml ticket_platform
```

### Шаг 4: Проверка статуса

```bash
# Статус всех сервисов
docker service ls

# Детальный статус конкретного сервиса
docker service ps ticket_platform_auth-service

# Логи сервиса
docker service logs ticket_platform_nginx-proxy

# Проверить работу через браузер
# Откройте http://localhost/health
```

### Шаг 5: Масштабирование (демонстрация)

```bash
# Увеличить количество реплик booking-service до 3
docker service scale ticket_platform_booking-service=3

# Проверить статус
docker service ps ticket_platform_booking-service
```

### Шаг 6: Остановка стека

```bash
# Удалить стек
docker stack rm ticket_platform

# Удалить секреты (опционально)
docker secret rm postgres_user postgres_password redis_password jwt_secret

# Удалить конфигурации (опционально)
docker config rm nginx_config
```

## 🎯 Что можно продемонстрировать

### 1. Архитектура микросервисов
- Показать структуру проекта: `tree` или `ls -R`
- Показать docker-compose.yml с описанием сервисов
- Показать сетевую архитектуру (3 сети: frontend, backend, database)

### 2. Контейнеризация
- Показать Dockerfile'ы каждого сервиса
- Показать multi-stage builds
- Показать health checks в Dockerfile'ах

### 3. Кластеризация (Docker Swarm)
- Показать docker-stack.yml
- Показать использование Docker Secrets
- Показать использование Docker Configs
- Показать масштабирование сервисов
- Показать overlay сети

### 4. CI/CD
- Показать файл `.github/workflows/deploy.yml`
- Объяснить этапы пайплайна
- Показать интеграцию с Docker Hub/Registry

### 5. Работа системы
- Показать запущенные контейнеры: `docker ps` или `docker-compose ps`
- Показать логи сервисов
- Показать работу API через curl или Postman
- Показать health checks всех сервисов

## 🔍 Проверка работоспособности

### Все сервисы должны отвечать:

```bash
# Nginx Gateway
curl http://localhost/health
# Ожидается: "healthy"

# Auth Service
curl http://localhost/api/auth/health
# Ожидается: {"status":"healthy","service":"auth-service"}

# Booking Service
curl http://localhost/api/booking/health
# Ожидается: {"status":"healthy","service":"booking-service"}

# Payment Service
curl http://localhost/api/payment/health
# Ожидается: {"status":"healthy","service":"payment-service"}

# Notification Service
curl http://localhost/api/notification/health
# Ожидается: {"status":"healthy","service":"notification-service"}
```

## 📊 Мониторинг

```bash
# Статистика использования ресурсов
docker stats

# Логи всех сервисов
docker-compose logs

# Логи конкретного сервиса
docker-compose logs auth-service

# Проверка сетей
docker network ls
docker network inspect ticket_backend_network
```

## ⚠️ Возможные проблемы и решения

### Проблема: Порты заняты
```bash
# Проверить, какие порты заняты
netstat -ano | findstr :80
netstat -ano | findstr :5432

# Изменить порты в docker-compose.yml при необходимости
```

### Проблема: Контейнеры не запускаются
```bash
# Проверить логи
docker-compose logs

# Проверить статус
docker-compose ps

# Пересобрать образы
docker-compose build --no-cache
docker-compose up -d
```

### Проблема: Ошибки подключения к БД
```bash
# Проверить, что postgres запущен
docker-compose ps postgres

# Проверить логи postgres
docker-compose logs postgres

# Проверить переменные окружения
docker-compose exec auth-service env | grep DB
```

## 📝 Примечания для демонстрации

1. **Для локальной демонстрации** используйте вариант 1 (Docker Compose)
2. **Для демонстрации кластеризации** используйте вариант 2 (Docker Swarm)
3. **Подготовьте скриншоты** работы системы заранее
4. **Подготовьте примеры запросов** к API (curl команды или Postman коллекцию)
5. **Покажите структуру проекта** и объясните архитектуру

## 🎓 Что показать преподавателю

1. ✅ Структура проекта и файлы
2. ✅ Docker Compose конфигурация
3. ✅ Docker Stack конфигурация для кластеризации
4. ✅ Dockerfile'ы с multi-stage builds
5. ✅ Использование Docker Secrets и Configs
6. ✅ Работающие сервисы (health checks)
7. ✅ API endpoints через nginx-proxy
8. ✅ Скрипт автоматизации развертывания
9. ✅ CI/CD конфигурация (GitHub Actions)

---

**Удачи на защите курсовой! 🎉**
