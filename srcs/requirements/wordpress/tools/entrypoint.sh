#!/bin/bash
set -e

# 1. Retrieve secrets if present
if [ -f /run/secrets/db_password ]; then
    MYSQL_PASSWORD=$(cat /run/secrets/db_password)
fi

if [ -f /run/secrets/credentials ]; then
    # Source credentials file if stored as KEY=VALUE
    export $(grep -v '^#' /run/secrets/credentials | xargs)
fi

# Ensure web directory exists
mkdir -p /var/www/html
cd /var/www/html

# 2. Wait for MariaDB to be responsive
echo "==> Waiting for MariaDB at mariadb:3306..."

for attempt in $(seq 1 30); do
    if mariadb -h mariadb -u "${MYSQL_USER}" -p"${MYSQL_PASSWORD}" -e "SELECT 1;" > /dev/null 2>&1; then
        echo "==> MariaDB is ready and reachable!"
        break
    fi

    if [ "$attempt" -eq 30 ]; then
        echo "ERROR: MariaDB did not become available after 30 attempts." >&2
        exit 1
    fi

    echo "MariaDB is unavailable - attempt ${attempt}/30. Retrying in 2 seconds..."
    sleep 2
done

# 3. Setup WordPress if not already configured
if [ ! -f /var/www/html/wp-config.php ]; then
    echo "==> Downloading WordPress core files..."
    wp core download --allow-root --path=/var/www/html

    echo "==> Creating wp-config.php..."
    wp config create \
        --allow-root \
        --path=/var/www/html \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${MYSQL_PASSWORD}" \
        --dbhost="mariadb:3306"

    echo "==> Installing WordPress site..."
    wp core install \
        --allow-root \
        --path=/var/www/html \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}"

    echo "==> Creating regular WordPress user (${WP_USER})..."
    wp user create \
        "${WP_USER}" \
        "${WP_USER_EMAIL}" \
        --role=editor \
        --user_pass="${WP_USER_PASSWORD}" \
        --allow-root \
        --path=/var/www/html

    echo "==> Setting web directory permissions..."
    chown -R www-data:www-data /var/www/html
    chmod -R 755 /var/www/html
    echo "==> WordPress installation finished successfully."
else
    echo "==> WordPress is already installed. Skipping setup."
fi

# 4. Start PHP-FPM in the foreground (PID 1)
# Create runtime directory for php-fpm PID and socket
mkdir -p /run/php
chown -R www-data:www-data /run/php

echo "==> Starting PHP-FPM in foreground (PID 1)..."
PHP_FPM_BIN=$(which php-fpm8.2 || which php-fpm8.1 || which php-fpm7.4 || which php-fpm)
exec "${PHP_FPM_BIN}" -F
