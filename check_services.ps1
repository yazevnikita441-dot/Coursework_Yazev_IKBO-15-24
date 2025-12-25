# Скрипт проверки работоспособности всех сервисов
# Для Windows PowerShell

Write-Host "=== Проверка работоспособности Ticket Platform ===" -ForegroundColor Green
Write-Host ""

# Проверка Docker
Write-Host "[1/6] Проверка Docker..." -ForegroundColor Yellow
try {
    $dockerVersion = docker --version
    Write-Host "✓ Docker установлен: $dockerVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Docker не установлен или не доступен" -ForegroundColor Red
    exit 1
}

# Проверка Docker Compose
Write-Host "[2/6] Проверка Docker Compose..." -ForegroundColor Yellow
try {
    $composeVersion = docker-compose --version
    Write-Host "✓ Docker Compose установлен: $composeVersion" -ForegroundColor Green
} catch {
    Write-Host "⚠ Docker Compose не найден, проверяю встроенную версию..." -ForegroundColor Yellow
    try {
        $composeVersion = docker compose version
        Write-Host "✓ Docker Compose (встроенный) установлен: $composeVersion" -ForegroundColor Green
    } catch {
        Write-Host "✗ Docker Compose не доступен" -ForegroundColor Red
        exit 1
    }
}

# Проверка запущенных контейнеров
Write-Host "[3/6] Проверка запущенных контейнеров..." -ForegroundColor Yellow
$containers = docker ps --format "{{.Names}}"
if ($containers -match "ticket-") {
    Write-Host "✓ Найдены запущенные контейнеры:" -ForegroundColor Green
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
} else {
    Write-Host "⚠ Контейнеры не запущены. Запустите: docker-compose up -d" -ForegroundColor Yellow
}

# Проверка health checks
Write-Host "[4/6] Проверка health checks..." -ForegroundColor Yellow
$services = @(
    @{Name="Nginx Gateway"; URL="http://localhost/health"},
    @{Name="Auth Service"; URL="http://localhost/api/auth/health"},
    @{Name="Booking Service"; URL="http://localhost/api/booking/health"},
    @{Name="Payment Service"; URL="http://localhost/api/payment/health"},
    @{Name="Notification Service"; URL="http://localhost/api/notification/health"}
)

foreach ($service in $services) {
    try {
        $response = Invoke-WebRequest -Uri $service.URL -Method Get -TimeoutSec 5 -UseBasicParsing
        if ($response.StatusCode -eq 200) {
            Write-Host "✓ $($service.Name): OK" -ForegroundColor Green
        } else {
            Write-Host "✗ $($service.Name): HTTP $($response.StatusCode)" -ForegroundColor Red
        }
    } catch {
        Write-Host "✗ $($service.Name): Недоступен" -ForegroundColor Red
    }
}

# Проверка сетей
Write-Host "[5/6] Проверка Docker сетей..." -ForegroundColor Yellow
$networks = docker network ls --format "{{.Name}}" | Select-String "ticket_"
if ($networks) {
    Write-Host "✓ Найдены сети:" -ForegroundColor Green
    docker network ls --filter "name=ticket_" --format "table {{.Name}}\t{{.Driver}}\t{{.Scope}}"
} else {
    Write-Host "⚠ Сети не найдены" -ForegroundColor Yellow
}

# Проверка volumes
Write-Host "[6/6] Проверка Docker volumes..." -ForegroundColor Yellow
$volumes = docker volume ls --format "{{.Name}}" | Select-String "ticket_"
if ($volumes) {
    Write-Host "✓ Найдены volumes:" -ForegroundColor Green
    docker volume ls --filter "name=ticket_" --format "table {{.Name}}\t{{.Driver}}"
} else {
    Write-Host "⚠ Volumes не найдены" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Проверка завершена ===" -ForegroundColor Green
Write-Host ""
Write-Host "Для запуска сервисов выполните:" -ForegroundColor Cyan
Write-Host "  docker-compose up -d" -ForegroundColor White
Write-Host ""
Write-Host "Для просмотра логов:" -ForegroundColor Cyan
Write-Host "  docker-compose logs -f" -ForegroundColor White
Write-Host ""
Write-Host "Для остановки сервисов:" -ForegroundColor Cyan
Write-Host "  docker-compose down" -ForegroundColor White
