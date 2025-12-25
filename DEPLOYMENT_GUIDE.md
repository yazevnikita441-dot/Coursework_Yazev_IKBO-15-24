# Руководство по развертыванию Ticket Platform

## Предварительные требования

- Docker Engine 20.10+
- Docker Compose 2.0+ (или встроенный в Docker)
- Git
- SSH доступ к серверам (для production)
- Минимум 4GB RAM, 2 CPU cores

## Быстрый старт

### 1. Локальная разработка

```bash
# Клонировать репозиторий
git clone <repository-url>
cd Coursework

# Создать .env файл
cp env.example .env
# Отредактировать .env с нужными значениями

# Сделать скрипт исполняемым
chmod +x deploy.sh

# Собрать и запустить
./deploy.sh build
./deploy.sh up

# Проверить статус
docker-compose ps
docker-compose logs -f
```

### 2. Production развертывание (Docker Swarm)

#### Шаг 1: Подготовка серверов

```bash
# На всех нодах установить Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Проверить установку
docker --version
```

#### Шаг 2: Инициализация Swarm кластера

На manager ноде:

```bash
# Инициализировать Swarm
docker swarm init --advertise-addr <MANAGER_IP>

# Сохранить команду join для worker нод (будет выведена)
# Пример: docker swarm join --token SWMTKN-1-xxx <MANAGER_IP>:2377
```

На worker нодах:

```bash
# Присоединиться к кластеру (используйте команду из вывода выше)
docker swarm join --token <TOKEN> <MANAGER_IP>:2377
```

Проверить статус кластера:

```bash
# На manager ноде
docker node ls
```

#### Шаг 3: Метки нод

```bash
# Назначить метку для ноды с БД
docker node update --label-add role=database <NODE_ID>

# Проверить метки
docker node inspect <NODE_ID> | grep -A 10 Labels
```

#### Шаг 4: Создание секретов

```bash
# На manager ноде
echo "ticket_user" | docker secret create postgres_user -
echo "secure_password_here" | docker secret create postgres_password -
echo "secure_redis_password" | docker secret create redis_password -
echo "your-jwt-secret-key-min-32-characters-long" | docker secret create jwt_secret -

# Проверить секреты
docker secret ls
```

#### Шаг 5: Создание конфигураций

```bash
# Создать nginx конфигурацию
docker config create nginx_config ./nginx-proxy/nginx.conf

# Проверить конфигурации
docker config ls
```

#### Шаг 6: Настройка Docker Registry

```bash
# Войти в Registry
docker login <REGISTRY_URL> -u <USERNAME> -p <PASSWORD>

# На всех нодах кластера
docker login <REGISTRY_URL> -u <USERNAME> -p <PASSWORD>
```

#### Шаг 7: Деплой стека

```bash
# Установить переменные окружения
export DOCKER_REGISTRY=<REGISTRY_URL>
export VERSION=latest

# Деплой
docker stack deploy -c docker-stack.yml ticket_platform

# Проверить статус
docker stack services ticket_platform
docker service ls
```

#### Шаг 8: Проверка деплоя

```bash
# Статус всех сервисов
docker service ls

# Детальный статус сервиса
docker service ps ticket_platform_auth-service

# Логи сервиса
docker service logs ticket_platform_nginx-proxy

# Health check
docker service ps ticket_platform_auth-service --no-trunc | grep -i unhealthy
```

## Использование deploy.sh

### Основные команды

```bash
# Проверка окружения
./deploy.sh check

# Сборка образов
./deploy.sh build

# Запуск локально (docker-compose)
./deploy.sh up

# Остановка локально
./deploy.sh down

# Инициализация Swarm
./deploy.sh swarm-init

# Создание секретов
./deploy.sh secrets

# Создание конфигураций
./deploy.sh configs

# Полный деплой в Swarm
./deploy.sh deploy

# Проверка статуса
./deploy.sh status

# Просмотр логов
./deploy.sh logs <service-name>

# Масштабирование
./deploy.sh scale <service-name> <replicas>

# Откат
./deploy.sh rollback <service-name>
```

## Операции управления

### Масштабирование сервисов

```bash
# Увеличить количество реплик booking-service до 5
docker service scale ticket_platform_booking-service=5

# Или через скрипт
./deploy.sh scale booking-service 5
```

### Обновление сервиса

```bash
# Обновить образ сервиса
docker service update \
  --image <REGISTRY>/auth-service:v2.0.0 \
  ticket_platform_auth-service

# Обновить с принудительным перезапуском
docker service update --force ticket_platform_auth-service
```

### Откат обновления

```bash
# Откатить к предыдущей версии
docker service update --rollback ticket_platform_auth-service

# Или через скрипт
./deploy.sh rollback auth-service
```

### Просмотр логов

```bash
# Логи сервиса
docker service logs ticket_platform_auth-service

# Следить за логами
docker service logs -f ticket_platform_auth-service

# Последние 100 строк
docker service logs --tail 100 ticket_platform_auth-service

# Логи конкретной задачи
docker service logs --task-id <TASK_ID> ticket_platform_auth-service
```

### Мониторинг ресурсов

```bash
# Статистика использования ресурсов
docker stats

# Статус сервисов
docker service ls

# Детальная информация о сервисе
docker service inspect ticket_platform_auth-service

# Статус задач
docker service ps ticket_platform_auth-service --no-trunc
```

## Устранение неполадок

### Сервис не запускается

```bash
# Проверить статус задач
docker service ps ticket_platform_auth-service --no-trunc

# Проверить логи
docker service logs ticket_platform_auth-service

# Проверить конфигурацию сети
docker network inspect ticket_backend_network

# Проверить секреты
docker secret ls
docker secret inspect postgres_password
```

### Проблемы с подключением к БД

```bash
# Проверить доступность postgres из контейнера
docker exec -it <auth-service-container> ping postgres
docker exec -it <auth-service-container> psql -h postgres -U ticket_user -d ticket_db

# Проверить секреты в контейнере
docker exec -it <auth-service-container> cat /run/secrets/postgres_password
```

### Проблемы с сетью

```bash
# Список сетей
docker network ls

# Детали сети
docker network inspect ticket_backend_network
docker network inspect ticket_database_network

# Проверить подключение контейнера к сети
docker inspect <container-id> | grep -A 20 Networks
```

### Проблемы с секретами

```bash
# Проверить существование секрета
docker secret ls | grep postgres_password

# Обновить секрет (требует пересоздания сервиса)
docker secret rm postgres_password
echo "new_password" | docker secret create postgres_password -
docker service update --secret-rm postgres_password --secret-add postgres_password ticket_platform_auth-service
```

### Очистка ресурсов

```bash
# Удалить стек
docker stack rm ticket_platform

# Удалить неиспользуемые сети
docker network prune

# Удалить неиспользуемые volumes
docker volume prune

# Удалить неиспользуемые образы
docker image prune -a

# Полная очистка (осторожно!)
docker system prune -a --volumes
```

## Бэкапы и восстановление

### Бэкап PostgreSQL

```bash
# Создать бэкап
docker exec $(docker ps -qf "name=ticket-postgres") \
  pg_dump -U ticket_user ticket_db > backup_$(date +%Y%m%d_%H%M%S).sql

# Восстановить из бэкапа
docker exec -i $(docker ps -qf "name=ticket-postgres") \
  psql -U ticket_user ticket_db < backup_20240101_120000.sql
```

### Бэкап Redis

```bash
# Создать snapshot
docker exec $(docker ps -qf "name=ticket-redis") redis-cli BGSAVE

# Скопировать dump.rdb
docker cp $(docker ps -qf "name=ticket-redis"):/data/dump.rdb ./redis_backup_$(date +%Y%m%d_%H%M%S).rdb
```

## Production рекомендации

1. **Безопасность:**
   - Используйте сильные пароли для секретов
   - Регулярно обновляйте образы
   - Настройте firewall правила
   - Используйте TLS для всех соединений

2. **Мониторинг:**
   - Настройте Prometheus + Grafana
   - Используйте ELK stack для логов
   - Настройте алерты

3. **Резервное копирование:**
   - Автоматизируйте бэкапы БД
   - Храните бэкапы в безопасном месте
   - Тестируйте восстановление

4. **Производительность:**
   - Мониторьте использование ресурсов
   - Настройте лимиты ресурсов для сервисов
   - Используйте load balancing

5. **Обновления:**
   - Тестируйте обновления в staging окружении
   - Используйте blue-green deployment
   - Поддерживайте план отката

## CI/CD интеграция

См. файлы:
- `.github/workflows/deploy.yml` - GitHub Actions пайплайн
- `.gitlab-ci.yml` - GitLab CI пайплайн

### Необходимые секреты для CI/CD

**GitHub Actions:**
- `DOCKER_REGISTRY`
- `DOCKER_REGISTRY_USER`
- `DOCKER_REGISTRY_PASSWORD`
- `SWARM_MANAGER_IP`
- `SWARM_MANAGER_USER`
- `SWARM_SSH_KEY`

**GitLab CI:**
- `SWARM_MANAGER_IP`
- `SWARM_MANAGER_USER`
- `SWARM_SSH_KEY`

