#!/bin/bash

# Скрипт проверки работоспособности всех сервисов
# Для Linux/Mac

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Проверка работоспособности Ticket Platform ===${NC}"
echo ""

# Проверка Docker
echo -e "${YELLOW}[1/6] Проверка Docker...${NC}"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    echo -e "${GREEN}✓ Docker установлен: $DOCKER_VERSION${NC}"
else
    echo -e "${RED}✗ Docker не установлен или не доступен${NC}"
    exit 1
fi

# Проверка Docker Compose
echo -e "${YELLOW}[2/6] Проверка Docker Compose...${NC}"
if command -v docker-compose &> /dev/null; then
    COMPOSE_VERSION=$(docker-compose --version)
    echo -e "${GREEN}✓ Docker Compose установлен: $COMPOSE_VERSION${NC}"
elif docker compose version &> /dev/null; then
    COMPOSE_VERSION=$(docker compose version)
    echo -e "${GREEN}✓ Docker Compose (встроенный) установлен: $COMPOSE_VERSION${NC}"
else
    echo -e "${RED}✗ Docker Compose не доступен${NC}"
    exit 1
fi

# Проверка запущенных контейнеров
echo -e "${YELLOW}[3/6] Проверка запущенных контейнеров...${NC}"
if docker ps --format "{{.Names}}" | grep -q "ticket-"; then
    echo -e "${GREEN}✓ Найдены запущенные контейнеры:${NC}"
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
else
    echo -e "${YELLOW}⚠ Контейнеры не запущены. Запустите: docker-compose up -d${NC}"
fi

# Проверка health checks
echo -e "${YELLOW}[4/6] Проверка health checks...${NC}"
services=(
    "Nginx Gateway:http://localhost/health"
    "Auth Service:http://localhost/api/auth/health"
    "Booking Service:http://localhost/api/booking/health"
    "Payment Service:http://localhost/api/payment/health"
    "Notification Service:http://localhost/api/notification/health"
)

for service_info in "${services[@]}"; do
    IFS=':' read -r name url <<< "$service_info"
    if curl -s -f -o /dev/null -w "%{http_code}" "$url" | grep -q "200"; then
        echo -e "${GREEN}✓ $name: OK${NC}"
    else
        echo -e "${RED}✗ $name: Недоступен${NC}"
    fi
done

# Проверка сетей
echo -e "${YELLOW}[5/6] Проверка Docker сетей...${NC}"
if docker network ls --format "{{.Name}}" | grep -q "ticket_"; then
    echo -e "${GREEN}✓ Найдены сети:${NC}"
    docker network ls --filter "name=ticket_" --format "table {{.Name}}\t{{.Driver}}\t{{.Scope}}"
else
    echo -e "${YELLOW}⚠ Сети не найдены${NC}"
fi

# Проверка volumes
echo -e "${YELLOW}[6/6] Проверка Docker volumes...${NC}"
if docker volume ls --format "{{.Name}}" | grep -q "ticket_"; then
    echo -e "${GREEN}✓ Найдены volumes:${NC}"
    docker volume ls --filter "name=ticket_" --format "table {{.Name}}\t{{.Driver}}"
else
    echo -e "${YELLOW}⚠ Volumes не найдены${NC}"
fi

echo ""
echo -e "${GREEN}=== Проверка завершена ===${NC}"
echo ""
echo -e "${CYAN}Для запуска сервисов выполните:${NC}"
echo -e "  ${NC}docker-compose up -d"
echo ""
echo -e "${CYAN}Для просмотра логов:${NC}"
echo -e "  ${NC}docker-compose logs -f"
echo ""
echo -e "${CYAN}Для остановки сервисов:${NC}"
echo -e "  ${NC}docker-compose down"
