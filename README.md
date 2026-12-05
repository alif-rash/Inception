*This project has been created as part of the 42 curriculum by raalifa.*

# Inception

## Description

**Inception** is a system administration project in the 42 curriculum designed to deepen practical knowledge of containerization and microservice architecture using **Docker** and **Docker Compose**.

The goal of this project is to build a secure, isolated multi-container web infrastructure completely from scratch. Each service runs in a dedicated container built from custom Dockerfiles based on the penultimate stable release of Debian (`debian:bookworm`), with no pre-built application images pulled from Docker Hub.

The stack consists of:
1. **NGINX**: The sole secure entrypoint to the infrastructure, serving traffic strictly over TLSv1.2 or TLSv1.3 on port 443.
2. **WordPress + PHP-FPM**: The application processing layer executing PHP scripts via FastCGI over port 9000, without an internal web server.
3. **MariaDB**: The relational database management system storing WordPress site data, listening internally on port 3306.

---

## Project Description & Architecture

### Infrastructure Overview

The infrastructure isolates responsibilities across three dedicated containers communicating over an internal Docker bridge network (`inception`):

- **Encrypted Gateway**: NGINX handles SSL/TLS termination on port `443`. It serves static files directly from the shared volume and forwards dynamic PHP requests to the WordPress container using the FastCGI protocol.
- **Application Engine**: PHP-FPM executes WordPress core code. Automated initialization is handled via WP-CLI inside the container's entrypoint script, creating both an administrator user (non-admin naming) and an editor user on first boot.
- **Database Vault**: MariaDB manages persistent application records. Root credentials and database user credentials are securely mounted from Docker Secrets and never baked into images.
- **Persistent Storage**: Data persistence for both WordPress website files and MariaDB database tables is handled via Docker named volumes configured to store files on the host machine at `/home/raalifa/data/`.

---

### Architectural Comparisons

#### 1. Virtual Machines vs Docker
| Feature | Virtual Machines (VM) | Docker Containers |
| :--- | :--- | :--- |
| **Architecture** | Runs on a Hypervisor (Type 1 or Type 2) with a complete guest OS including kernel, device drivers, and system utilities. | Runs directly on the host Linux kernel, isolating processes using kernel features (**Namespaces** and **Cgroups**). |
| **Startup Time** | Minutes (must boot the entire guest OS). | Milliseconds to seconds (instantiates isolated process directly). |
| **Resource Overhead** | High memory and disk footprint; pre-allocates RAM and CPU cores. | Extremely lightweight; shares host kernel and allocates system resources dynamically. |
| **Isolation** | Hardware-level virtualization providing strong security boundaries. | Process-level isolation providing sufficient segregation with minimal overhead. |

#### 2. Secrets vs Environment Variables
| Feature | Environment Variables | Docker Secrets |
| :--- | :--- | :--- |
| **Storage & Visibility** | Stored in process memory and visible in plain text via `docker inspect`, container logs, and `/proc/<pid>/environ`. | Mounted into an in-memory `tmpfs` file system at `/run/secrets/<name>` inside the container. |
| **Security Risk** | High risk of accidental leakage through child processes, crash reports, or Git commits. | Confidential; never written to container disk or exposed in container inspect data. |
| **Lifecycle** | Static string available globally to all processes in the container environment. | File-based access restricted by file permissions, decoupled from process environment. |

#### 3. Docker Network vs Host Network
| Feature | Docker Network (Bridge) | Host Network (`network: host`) |
| :--- | :--- | :--- |
| **Isolation** | Containers run in their own network namespace with private IP addresses and a dedicated virtual bridge. | Container bypasses network virtualization and shares the host machine's network stack directly. |
| **Port Conflicts** | Containers can internally use standard ports (e.g., 3306, 9000) without colliding with host ports or other containers. | Port conflicts occur immediately if a port is already in use on the host system. |
| **DNS Resolution** | Provides automatic internal DNS resolution by container and service name (e.g. `mariadb`, `wordpress`). | No container-level DNS resolution; communication relies on `localhost` or explicit host network configuration. |
| **Security** | Services like MariaDB are isolated from external traffic and accessible only to containers in the same network. | All container ports become directly reachable on the host interface unless blocked by host firewall rules. |

#### 4. Docker Volumes vs Bind Mounts
| Feature | Docker Named Volumes | Bind Mounts |
| :--- | :--- | :--- |
| **Management** | Managed entirely by Docker (`docker volume create`, `inspect`, `ls`, `rm`). | Direct mapping of an arbitrary file or directory from the host filesystem into a container. |
| **Portability** | Highly portable across environments and operating systems; abstracts underlying host storage mechanisms. | Dependent on host filesystem hierarchy and specific directory structures. |
| **Safety & Subject Compliance** | Enforces Docker lifecycle rules; in this project, configured via local driver options to map to `/home/raalifa/data/`. | Direct raw paths bypass Docker volume management controls and are explicitly forbidden for persistent storages by the subject. |

---

## Instructions

### Prerequisites
- Operating System: Linux (Debian/Ubuntu recommended) or Linux VM.
- Installed tools: `make`, `docker` (version 20+), `docker compose` (v2 plugin).
- Domain mapping: Map `raalifa.42.fr` in `/etc/hosts`:
  - When accessing the site from **inside the VM**, point `raalifa.42.fr` to `127.0.0.1`:
    ```bash
    echo "127.0.0.1 raalifa.42.fr" | sudo tee -a /etc/hosts
    ```
  - When accessing the site from the **host machine**, map `raalifa.42.fr` in your host machine's `/etc/hosts` to the **VM's IP address** instead of `127.0.0.1`.

### Build and Launch
1. Ensure `srcs/.env` exists with the required non-sensitive parameters (`DOMAIN_NAME`, `MYSQL_DATABASE`, `MYSQL_USER`, `WP_TITLE`, `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`, `WP_USER`, `WP_USER_EMAIL` — see [DEV_DOC.md](DEV_DOC.md) for an example).
2. Ensure the secret files exist in the `secrets/` directory (`credentials.txt`, `db_password.txt`, `db_root_password.txt` — see [DEV_DOC.md](DEV_DOC.md) for the exact format).
3. Build and start the entire stack:
   ```bash
   make
   # or
   make up
   ```
4. Access the website:
   - Web application: `https://raalifa.42.fr`
   - Admin panel: `https://raalifa.42.fr/wp-login.php`

### Management Commands
- Build images without starting containers: `make build`
- Build (if needed) and start containers in the background: `make` or `make up`
- View container status: `make status`
- Stream service logs: `make logs`
- Stop running containers (without removing them): `make stop`
- Start stopped containers: `make start`
- Stop and remove containers and the network (preserves volumes, images, and `/home/raalifa/data`): `make down`
- Alias for `make down` (stops and removes containers and the network; does not remove images): `make clean`
- Full reset (stops and removes containers, network, volumes, service images, and `/home/raalifa/data`): `make fclean`
- Full reset followed by rebuild and launch: `make re`

---

## Resources

### Documentation & References
- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Specification](https://docs.docker.com/compose/)
- [NGINX Documentation](https://nginx.org/en/docs/)
- [PHP-FPM Documentation](https://www.php.net/manual/en/install.fpm.php)
- [WP-CLI Command Reference](https://developer.wordpress.org/cli/commands/)
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/)
- [Mozilla SSL Configuration Generator](https://ssl-config.mozilla.org/)

### AI Usage Declaration
AI tools were used as learning and development assistance throughout this project. They helped me understand Docker, Docker Compose, networking, volumes, NGINX, PHP-FPM and MariaDB. I also used AI to help troubleshoot configuration issues, review Dockerfiles and entrypoint scripts, and improve project documentation. I tested the implementation myself and verified that the containers, services and website work correctly.
