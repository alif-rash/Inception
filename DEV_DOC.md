# Inception - Developer Documentation (DEV_DOC.md)

This documentation details the technical architecture, development workflows, debugging procedures, and persistence mechanisms of the Inception stack.

---

## 1. Environment Setup from Scratch

### Prerequisites
- Linux OS (Debian 11/12, Ubuntu 22.04+, or Linux VM).
- System Packages: `docker.io` (or `docker-ce`), `docker-compose-plugin`, `make`, `curl`, `git`.
- Local DNS configuration (when accessing the site from inside the VM; from the host machine, map `raalifa.42.fr` to the VM's IP address instead):
  ```bash
  echo "127.0.0.1 raalifa.42.fr" | sudo tee -a /etc/hosts
  ```

### File Hierarchy & Secrets Preparation
1. Clone the repository and navigate to the project directory:
   ```bash
   git clone <repository_url> Inception
   cd Inception
   ```

2. Create the `.env` configuration file in `srcs/` with the required non-sensitive variables:
   ```bash
   cat << EOF > srcs/.env
   DOMAIN_NAME=raalifa.42.fr
   MYSQL_DATABASE=wordpress
   MYSQL_USER=wpuser
   WP_TITLE=Inception 42
   WP_ADMIN_USER=chief_raalifa
   WP_ADMIN_EMAIL=chief_raalifa@student.42.fr
   WP_USER=editor_raalifa
   WP_USER_EMAIL=editor@student.42.fr
   EOF
   ```

3. Populate the required secret files inside the `secrets/` directory:
   ```bash
   mkdir -p secrets
   echo "your_mariadb_user_password" > secrets/db_password.txt
   echo "your_mariadb_root_password" > secrets/db_root_password.txt
   cat << EOF > secrets/credentials.txt
   WP_ADMIN_PASSWORD=your_admin_password
   WP_USER_PASSWORD=your_user_password
   EOF
   chmod 600 secrets/*
   ```

---

## 2. Build & Launching the Infrastructure

The build and launch lifecycles are orchestrated through `make`, wrapping `docker compose`:

```bash
# Full build and launch
make
```

### Under the Hood:
1. `make` ensures the persistent directories exist on the host:
   - `/home/raalifa/data/mariadb`
   - `/home/raalifa/data/wordpress`
2. `docker compose` invokes the respective Dockerfiles under `srcs/requirements/`:
   - Builds `mariadb` image.
   - Builds `wordpress` image (pulling WP-CLI and configuring PHP-FPM).
   - Builds `nginx` image (generating the TLS certificate).
3. Containers are connected via the user-defined bridge network `inception`.
4. Named volumes are mounted to their dedicated host paths via local driver options.

---

## 3. Container, Network & Volume Management Commands

### Container Operations
- **List running containers**:
  ```bash
  make status
  # or
  docker compose -f srcs/docker-compose.yml --env-file srcs/.env ps
  ```

- **Execute an interactive shell inside a container**:
  ```bash
  docker exec -it nginx bash
  docker exec -it wordpress bash
  docker exec -it mariadb bash
  ```

- **Inspect restart policy and crash handling**:
  ```bash
  docker inspect --format '{{.HostConfig.RestartPolicy.Name}}' mariadb
  ```

### Network Diagnostics
- **Inspect the internal network**:
  ```bash
  docker network inspect inception
  ```
  *(Displays assigned internal IPs for each container and confirms bridge isolation).*

- **Test internal DNS resolution between containers**:
  ```bash
  docker exec -it wordpress mariadb-admin -h mariadb -u wpuser -p ping
  ```

### Volume Diagnostics
- **Inspect named volume mappings**:
  ```bash
  docker volume inspect mariadb_data
  docker volume inspect wordpress_data
  ```

---

## 4. Data Storage and Persistence Mechanism

### Storage Paths
The 42 subject mandates that persistent data must end up in `/home/login/data` on the host machine while remaining **Docker named volumes**:

- **Database Files**: `/home/raalifa/data/mariadb`
- **WordPress Core & Uploads**: `/home/raalifa/data/wordpress`

### Driver Configuration Syntax
Inside `srcs/docker-compose.yml`, this constraint is satisfied using Docker's `local` volume driver with bind options:
```yaml
volumes:
  mariadb_data:
    name: mariadb_data
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/raalifa/data/mariadb
  wordpress_data:
    name: wordpress_data
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/raalifa/data/wordpress
```

### Persistence Verification:
1. Create a sample post or change site title in WordPress.
2. Stop and remove the containers:
   ```bash
   make down
   ```
3. Check the host directory contents:
   ```bash
   ls -la /home/raalifa/data/mariadb
   ls -la /home/raalifa/data/wordpress
   ```
4. Restart the stack (`make up`). All changes, posts, and configurations persist unchanged.
