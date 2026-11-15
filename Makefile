NAME		= inception
COMPOSE_FILE	= srcs/docker-compose.yml
ENV_FILE	= srcs/.env
DATA_DIR	= /home/raalifa/data
WP_DATA		= $(DATA_DIR)/wordpress
DB_DATA		= $(DATA_DIR)/mariadb

DOCKER_COMPOSE	= docker compose -f $(COMPOSE_FILE) --env-file $(ENV_FILE)

all: prepare up

prepare:
	@mkdir -p $(WP_DATA) $(DB_DATA)

build: prepare
	@$(DOCKER_COMPOSE) build

up: prepare
	@$(DOCKER_COMPOSE) up -d --build

down:
	@$(DOCKER_COMPOSE) down

stop:
	@$(DOCKER_COMPOSE) stop

start:
	@$(DOCKER_COMPOSE) start

status:
	@$(DOCKER_COMPOSE) ps

logs:
	@$(DOCKER_COMPOSE) logs -f

clean: down
	@docker system prune -f

fclean:
	@echo "Stopping and removing all Inception containers, volumes, and images..."
	@$(DOCKER_COMPOSE) down -v --rmi all --remove-orphans 2>/dev/null || true
	@docker system prune -af --volumes 2>/dev/null || true
	@sudo rm -rf $(DATA_DIR) 2>/dev/null || rm -rf $(DATA_DIR) 2>/dev/null || true
	@echo "Cleanup completed."

re: fclean all

.PHONY: all prepare build up down stop start status logs clean fclean re
