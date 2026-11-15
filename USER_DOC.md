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

- **Completely shut down the infrastructure**:
  ```bash
  make down
  ```

---

## 3. Accessing the Website and Administration Panel

Before browsing, ensure your computer maps the domain `raalifa.42.fr` to `127.0.0.1` in `/etc/hosts`:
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

All sensitive credentials and passwords are stored in the `secrets/` directory on the host machine. These files are ignored by version control to guarantee security:

- **WordPress Administrator and User Accounts**:
  Located in: `secrets/credentials.txt`
  - Default Admin Username: `chief_raalifa` (Compliant with 42 rules: does not contain "admin")
  - Default Author Username: `editor_raalifa`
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
   docker compose -f srcs/docker-compose.yml logs -f nginx
   docker compose -f srcs/docker-compose.yml logs -f wordpress
   docker compose -f srcs/docker-compose.yml logs -f mariadb
   ```

3. **Verify HTTPS connection via command line**:
   ```bash
   curl -kI https://raalifa.42.fr
   ```
   Should return an `HTTP/2 200` or `HTTP/1.1 200 OK` response.
