# Решение проблем с Docker

## Проблема: Ошибка подключения к Docker Hub через прокси

### Симптомы:
```
Error response from daemon: failed to resolve reference "docker.io/library/redis:7-alpine": 
failed to do request: Head "https://registry-1.docker.io/v2/library/redis/manifests/7-alpine": 
writing response to registry-1.docker.io:443: connecting to 127.0.0.1:10801: 
dial tcp 127.0.0.1:10801: connectex: No connection could be made because the target machine actively refused it.
```

### Причина:
Docker настроен на использование прокси-сервера, но прокси недоступен или настроен неправильно.

### Решения:

#### Вариант 1: Отключить прокси в Docker Desktop (рекомендуется)

1. Откройте Docker Desktop
2. Перейдите в Settings (⚙️) → Resources → Proxies
3. Снимите галочку с "Manual proxy configuration" или удалите настройки прокси
4. Нажмите "Apply & Restart"

#### Вариант 2: Проверить/исправить настройки прокси

Если вам действительно нужен прокси:

1. Убедитесь, что прокси-сервер запущен и доступен
2. Проверьте правильность адреса и порта прокси
3. В Docker Desktop → Settings → Resources → Proxies укажите правильные настройки:
   - HTTP Proxy: `http://your-proxy:port`
   - HTTPS Proxy: `http://your-proxy:port`
   - No Proxy: `localhost,127.0.0.1`

#### Вариант 3: Настроить через файл config.json (для Docker Desktop)

Отредактируйте файл `%USERPROFILE%\.docker\config.json`:

```json
{
  "proxies": {
    "default": {
      "httpProxy": "",
      "httpsProxy": "",
      "noProxy": "localhost,127.0.0.1"
    }
  }
}
```

Или удалите секцию `proxies` полностью, если прокси не нужен.

#### Вариант 4: Использовать переменные окружения системы

Убедитесь, что системные переменные окружения не устанавливают прокси для Docker:
- Проверьте `HTTP_PROXY`, `HTTPS_PROXY`, `http_proxy`, `https_proxy`
- Если они установлены, либо удалите их, либо добавьте Docker в исключения

### Проверка после исправления:

```bash
# Проверить настройки Docker
docker info | findstr "Proxy"

# Попробовать скачать образ
docker pull redis:7-alpine

# Запустить docker-compose
docker-compose up -d
```

## Другие возможные проблемы

### Проблема с версией docker-compose.yml

**Предупреждение:**
```
the attribute `version` is obsolete, it will be ignored
```

**Решение:** Удалите строку `version: '3.8'` из начала файла docker-compose.yml (уже исправлено).

### Проблема с доступом к Docker Hub

Если проблема сохраняется после отключения прокси:

1. Проверьте интернет-соединение
2. Проверьте, не заблокирован ли Docker Hub файрволом
3. Попробуйте использовать альтернативный registry или зеркало

### Проблема с правами доступа

На Windows убедитесь, что:
- Docker Desktop запущен от имени администратора (если требуется)
- У вас есть права на использование Docker

