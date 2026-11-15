#!/bin/bash
set -e

# Read passwords from Docker secrets if present, fallback to env vars
if [ -f /run/secrets/db_password ]; then
    MYSQL_PASSWORD=$(cat /run/secrets/db_password)
fi
if [ -f /run/secrets/db_root_password ]; then
    MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)
fi

# Ensure runtime directories exist with appropriate ownership
mkdir -p /run/mysqld /var/lib/mysql
chown -R mysql:mysql /run/mysqld /var/lib/mysql

# Only run initialization on first startup when database directory is missing
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
    echo "==> Initializing MariaDB database tables..."
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql --skip-test-db > /dev/null

    echo "==> Starting temporary MariaDB daemon for setup..."
    mysqld --user=mysql --skip-networking &
    pid="$!"

    # Wait until MariaDB daemon is responsive
    for i in $(seq 1 30); do
        if mariadb-admin ping --silent; then
            break
        fi
        sleep 1
    done

    if ! mariadb-admin ping --silent; then
        echo "Error: MariaDB temporary daemon failed to start"
        exit 1
    fi

    echo "==> Provisioning database, user, and securing root password..."
    mariadb -u root << EOF
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

    echo "==> Gracefully shutting down temporary MariaDB daemon..."
    mariadb-admin -u root -p"${MYSQL_ROOT_PASSWORD}" shutdown
    wait "$pid"
    echo "==> MariaDB initial setup completed successfully."
else
    echo "==> Database '${MYSQL_DATABASE}' already exists. Skipping initialization."
fi

# Start MariaDB in the foreground as PID 1
echo "==> Starting MariaDB in foreground (PID 1)..."
exec mysqld --user=mysql

