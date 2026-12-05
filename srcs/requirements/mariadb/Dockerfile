FROM debian:bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
    mariadb-server \
    mariadb-client \
    && rm -rf /var/lib/apt/lists/*

COPY conf/mariadb-config.cnf /etc/mysql/mariadb.conf.d/mariadb-config.cnf
COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod 644 /etc/mysql/mariadb.conf.d/mariadb-config.cnf \
    && chmod +x /usr/local/bin/entrypoint.sh \
    && mkdir -p /run/mysqld \
    && chown -R mysql:mysql /run/mysqld

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
