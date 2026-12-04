#!/bin/sh
set -e

cd /var/www/html

# Ensure required writable directories exist
mkdir -p storage/app/public/avatars \
         storage/framework/cache/data \
         storage/framework/sessions \
         storage/framework/views \
         storage/logs \
         bootstrap/cache

if [ "${APP_ENV:-local}" = "production" ]; then
    # Fail fast in production if APP_KEY is not explicitly provided
    if [ -z "${APP_KEY:-}" ]; then
        echo "[backend] FATAL: APP_KEY must be set in production environment." >&2
        exit 1
    fi
else
    chmod -R 775 storage bootstrap/cache 2>/dev/null || true

    # Install vendor automatically in dev bind-mount if missing
    if [ ! -f vendor/autoload.php ]; then
        echo "[backend] Installing composer dependencies..."
        composer install --no-interaction --prefer-dist
    fi

    # Dev convenience: create .env & APP_KEY if absent
    if [ ! -f .env ] && [ -f .env.example ]; then
        cp .env.example .env
    fi

    if [ -z "${APP_KEY:-}" ] && ! grep -qE '^APP_KEY=base64:.+' .env 2>/dev/null; then
        echo "[backend] Generating APP_KEY for local dev..."
        php artisan key:generate --force --no-interaction
    fi
fi

# Wait for MySQL database if configured
if [ "${DB_CONNECTION:-mysql}" = "mysql" ]; then
    echo "[backend] Waiting for MySQL at ${DB_HOST:-db}:${DB_PORT:-3306}..."
    MAX_RETRIES=30
    COUNT=0
    until php -r "
        try {
            new PDO(
                'mysql:host=' . getenv('DB_HOST') . ';port=' . (getenv('DB_PORT') ?: '3306') . ';dbname=' . getenv('DB_DATABASE'),
                getenv('DB_USERNAME'),
                getenv('DB_PASSWORD'),
                [PDO::ATTR_TIMEOUT => 2]
            );
            exit(0);
        } catch (Throwable \$e) {
            exit(1);
        }
    "; do
        COUNT=$((COUNT + 1))
        if [ "$COUNT" -ge "$MAX_RETRIES" ]; then
            echo "[backend] ERROR: Could not connect to MySQL after ${MAX_RETRIES} attempts." >&2
            exit 1
        fi
        sleep 2
    done
    echo "[backend] MySQL is ready."
fi

# Ensure public storage symlink exists (used in dev server)
if [ "${APP_ENV:-local}" != "production" ] && [ ! -L public/storage ]; then
    php artisan storage:link --no-interaction 2>/dev/null || true
fi

# Run migrations and idempotent seeding
if [ "${AUTO_MIGRATE:-true}" = "true" ]; then
    echo "[backend] Running database migrations..."
    php artisan migrate --force --no-interaction
fi

if [ "${AUTO_SEED:-true}" = "true" ]; then
    echo "[backend] Running idempotent database seeder..."
    php artisan db:seed --force --no-interaction
fi

# Optimize caches in production; clear caches in local dev
if [ "${APP_ENV:-local}" = "production" ]; then
    php artisan optimize --no-interaction
else
    php artisan optimize:clear --no-interaction 2>/dev/null || true
fi

exec "$@"
