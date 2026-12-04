# syntax=docker/dockerfile:1

# --- Extension Builder stage ---
FROM php:8.4-fpm-alpine AS builder

WORKDIR /var/www/html

RUN apk add --no-cache \
        freetype-dev \
        icu-dev \
        libjpeg-turbo-dev \
        libpng-dev \
        libzip-dev \
        oniguruma-dev \
        sqlite-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        bcmath \
        exif \
        gd \
        intl \
        mbstring \
        opcache \
        pcntl \
        pdo_mysql \
        pdo_sqlite \
        zip \
    && rm -rf /var/cache/apk/*

# --- Development stage ---
FROM builder AS dev

RUN apk add --no-cache bash curl unzip && rm -rf /var/cache/apk/*
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
COPY docker/php.ini /usr/local/etc/php/conf.d/99-moneytrack.ini
RUN echo "opcache.validate_timestamps = 1" > /usr/local/etc/php/conf.d/99-dev-opcache.ini \
    && echo "display_errors = On" >> /usr/local/etc/php/conf.d/99-dev-opcache.ini \
    && echo "allow_url_fopen = On" >> /usr/local/etc/php/conf.d/99-dev-opcache.ini
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod +x /usr/local/bin/entrypoint.sh

COPY composer.json composer.lock ./
RUN composer install --no-interaction --prefer-dist --no-scripts --no-autoloader

COPY . .
RUN composer dump-autoload --optimize

EXPOSE 8000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php", "artisan", "serve", "--host=0.0.0.0", "--port=8000"]

# --- Production Vendor Builder stage ---
FROM builder AS prod-vendor

RUN apk add --no-cache unzip && rm -rf /var/cache/apk/*
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --prefer-dist --no-scripts --no-autoloader

COPY . .
RUN composer dump-autoload --optimize --no-dev

# --- Lean Hardened Production stage (non-root www-data, no build/dev tools) ---
FROM php:8.4-fpm-alpine AS prod

WORKDIR /var/www/html

# Install runtime shared libraries only (no *-dev headers, no composer/curl/bash/unzip)
RUN apk add --no-cache \
        freetype \
        icu-libs \
        libjpeg-turbo \
        libpng \
        libzip \
        oniguruma \
        sqlite-libs \
    && rm -rf /var/cache/apk/*

# Copy compiled PHP extensions & ini configs from builder
COPY --from=builder /usr/local/lib/php/extensions/ /usr/local/lib/php/extensions/
COPY --from=builder /usr/local/etc/php/conf.d/ /usr/local/etc/php/conf.d/

COPY docker/php.ini /usr/local/etc/php/conf.d/99-moneytrack.ini
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod 755 /usr/local/bin/entrypoint.sh

# Copy application & production vendor owned by www-data
COPY --from=prod-vendor --chown=www-data:www-data /var/www/html /var/www/html

RUN mkdir -p storage/app/public/avatars \
             storage/framework/cache/data \
             storage/framework/sessions \
             storage/framework/views \
             storage/logs \
             bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache

USER www-data

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php-fpm"]
