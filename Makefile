# =============================================================================
# Geo-Block Proxy Makefile - Quick Commands
# =============================================================================

.PHONY: help up down restart logs status test clean setup

help: ## Show this help message
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "🌐 Geo-Block Proxy Management Commands"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'
	@echo ""

setup: ## Initial setup - create .env file and directories
	@echo "🔧 Setting up Proxy Gateway..."
	@if [ ! -f .env ]; then \
		cp env.example .env; \
		echo "✓ Created .env file - EDIT THIS FILE with your NordVPN token!"; \
	else \
		echo "✓ .env file already exists"; \
	fi
	@mkdir -p config/coredns config/pihole config/logs
	@chmod +x scripts/*.sh
	@echo "✅ Setup complete!"
	@echo ""
	@echo "⚠️  IMPORTANT: Edit .env and add your NordVPN token!"

up: ## Start all services
	@echo "🚀 Starting Proxy Gateway..."
	docker compose up -d
	@echo "✅ Services started!"

down: ## Stop all services
	@echo "🛑 Stopping Proxy Gateway..."
	docker compose down

restart: ## Restart all services
	@echo "🔄 Restarting Proxy Gateway..."
	docker compose restart

logs: ## Show logs from all services
	docker compose logs -f

logs-master: ## Show logs for the SNI Proxy dispatcher
	docker compose logs -f proxy-master

logs-uk: ## Show UK VPN sidecar logs
	docker compose logs -f gluetun-uk

logs-fr: ## Show France VPN sidecar logs
	docker compose logs -f gluetun-fr

status: ## Check VPN status and public IPs
	@./scripts/check-vpn-status.sh

test: ## Run geoblocking verification tests
	@./scripts/test-geoblocking.sh

test-sni: ## Test SNI routing for a specific domain
	@./scripts/test-sni-routing.sh

test-dns: ## Test DNS resolution for blocked domains
	@./scripts/test-tld-resolution.sh

shell-master: ## Open shell in proxy-master container
	@docker exec -it proxy-master /bin/sh

shell-uk: ## Open shell in UK VPN container
	@docker exec -it gluetun-uk /bin/sh

shell-fr: ## Open shell in France VPN container
	@docker exec -it gluetun-fr /bin/sh

clean: ## Stop services and remove volumes
	@echo "⚠️  This will delete all persistent data (Pi-hole logs, etc.)!"
	@read -p "Are you sure? (y/N) " confirm && [ "$$confirm" = "y" ] || exit 1
	docker compose down -v
	@echo "✅ Cleaned up"

backup: ## Backup configurations
	@echo "💾 Backing up configurations..."
	@mkdir -p backups
	@tar -czf backups/proxy-gateway-backup-$(shell date +%Y%m%d-%H%M%S).tar.gz config/ docker-compose.yml .env
	@echo "✅ Backup created in backups/"