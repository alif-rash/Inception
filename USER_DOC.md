# Inception - User Documentation (USER_DOC.md)

This document provides clear, simple guidelines for administrators and end users operating the Inception web infrastructure.

---

## 1. Services Provided by the Stack

The infrastructure provides a fully functional, highly secure WordPress publishing platform composed of three microservices:

| Service | Function | Accessible Ports |
| :--- | :--- | :--- |
| **NGINX** | Secure web server and TLS reverse proxy acting as the front gate to the entire system. | Port `443` (HTTPS) |
| **WordPress + PHP-FPM** | The application engine executing WordPress core logic and preparing dynamic web content. | Port `9000` (Internal network only) |
| **MariaDB** | The relational database holding all website posts, configuration, and user accounts. | Port `3306` (Internal network only) |

---

## 2. Starting and Stopping the Project

All operational lifecycle commands are automated through the root `Makefile`:

- **Start the infrastructure**:
  ```bash
  make
  ```
  *(Creates required data directories, builds containers if needed, and starts all services in the background).*

- **Stop the infrastructure (without deleting data)**:
  ```bash
  make stop
  ```

- **Resume stopped services**:
  ```bash
  make start
  ```

- **Stop and remove containers and the network (preserves volumes, images, and `/home/raalifa/data`)**:
  ```bash
  make down
  ```
  *(To also remove volumes, service images, and `/home/raalifa/data`, run `make fclean`.)*

---

## 3. Accessing the Website and Administration Panel

Before browsing, ensure `raalifa.42.fr` is mapped in `/etc/hosts` (use `127.0.0.1` when browsing from inside the VM, or the VM's IP address when browsing from the host machine):
```bash
127.0.0.1 raalifa.42.fr
```

### Access URLs:
- **Public WordPress Website**:
  Navigate to: `https://raalifa.42.fr`
  *(Note: Because a self-signed SSL certificate is used for the 42 domain, your browser will display a security warning. Click "Advanced" -> "Proceed to site").*

- **WordPress Administration Dashboard**:
  Navigate to: `https://raalifa.42.fr/wp-login.php`

---

## 4. Locating and Managing Credentials

Non-sensitive configuration (domain name, database name/user, site title, and WordPress usernames/emails) is stored in `srcs/.env`. All sensitive credentials and passwords are stored in the `secrets/` directory on the host machine. Both are ignored by version control to guarantee security:

- **WordPress Administrator and User Accounts**:
  Located in: `secrets/credentials.txt` (usernames in `srcs/.env`)
  - Default Admin Username: `chief_raalifa` (Compliant with 42 rules: does not contain "admin")
  - Default Editor Username: `editor_raalifa`
  - Passwords can be inspected or updated directly inside `secrets/credentials.txt` prior to initial installation.

- **Database User Password**:
  Located in: `secrets/db_password.txt`

- **Database Root Password**:
  Located in: `secrets/db_root_password.txt`

---

## 5. Checking Service Health and Status

To confirm that all components are functioning as expected:

1. **Verify container status**:
   ```bash
   make status
   ```
   All three containers (`nginx`, `wordpress`, `mariadb`) should indicate an `Up` status.

2. **Inspect live service logs**:
   ```bash
   make logs
   ```
   To view logs for a specific service:
   ```bash
   docker compose -f srcs/docker-compose.yml --env-file srcs/.env logs -f nginx
   docker compose -f srcs/docker-compose.yml --env-file srcs/.env logs -f wordpress
   docker compose -f srcs/docker-compose.yml --env-file srcs/.env logs -f mariadb
   ```

3. **Verify HTTPS connection via command line**:
   ```bash
   curl -kI https://raalifa.42.fr
   ```
   Should return an `HTTP/1.1 200 OK` response once WordPress initialization has completed.
