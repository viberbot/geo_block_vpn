# =============================================================================
# VPN Gateway Makefile - Quick Commands
# =============================================================================

.PHONY: help up down restart logs status test monitor qr clean setup

help: ## Show this help message
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "🌐 VPN Gateway Management Commands"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'
	@echo ""

setup: ## Initial setup - create .env file and directories
	@echo "🔧 Setting up VPN Gateway..."
	@if [ ! -f .env ]; then \
		cp env.example .env; \
		echo "✓ Created .env file - EDIT THIS FILE with your NordVPN token!"; \
	else \
		echo "✓ .env file already exists"; \
	fi
	@mkdir -p config/wireguard config/coredns config/pihole config/domains config/logs config/ipsets
	@chmod +x scripts/*.sh
	@echo "✅ Setup complete!"
	@echo ""
	@echo "⚠️  IMPORTANT: Edit .env and add your NordVPN token!"
	@echo "   Get it from: https://my.nordaccount.com/dashboard/nordvpn/access-tokens"

up: ## Start all services
	@echo "🚀 Starting VPN Gateway..."
	docker compose up -d
	@sleep 5
	@echo "⏳ Initializing gateway (this may take a minute)..."
	@sleep 10
	@docker exec wireguard-gateway /scripts/init-gateway.sh || true
	@echo ""
	@echo "✅ VPN Gateway is running!"
	@echo "   Run 'make qr' to see client QR codes"
	@echo "   Run 'make status' to check VPN status"

down: ## Stop all services
	@echo "🛑 Stopping VPN Gateway..."
	docker compose down

restart: ## Restart all services
	@echo "🔄 Restarting VPN Gateway..."
	docker compose restart
	@sleep 10
	@docker exec wireguard-gateway /scripts/init-gateway.sh || true

logs: ## Show logs from all services
	docker compose logs -f

logs-wireguard: ## Show WireGuard logs only
	docker compose logs -f wireguard

logs-uk: ## Show UK VPN logs
	docker compose logs -f nordvpn-uk

logs-fr: ## Show France VPN logs
	docker compose logs -f nordvpn-fr

status: ## Check VPN status and public IPs
	@./scripts/check-vpn-status.sh

test: ## Test routing configuration
	@docker exec wireguard-gateway /scripts/test-routing.sh

test-full: ## Full test suite without needing a client
	@docker exec wireguard-gateway /scripts/test-without-client.sh

test-streaming: ## Test actual streaming sites
	@./scripts/simulate-client.sh

monitor: ## Real-time traffic monitoring
	@docker exec -it wireguard-gateway /scripts/monitor.sh

qr: ## Show WireGuard client QR codes
	@docker exec wireguard-gateway /scripts/show-qr-codes.sh

update-ips: ## Manually update IP sets from domain lists
	@echo "🔄 Updating IP sets..."
	@docker exec wireguard-gateway /scripts/dns-to-ipset.sh

shell: ## Open shell in WireGuard container
	@docker exec -it wireguard-gateway /bin/bash

shell-uk: ## Open shell in UK VPN container
	@docker exec -it nordvpn-uk /bin/bash

shell-fr: ## Open shell in France VPN container
	@docker exec -it nordvpn-fr /bin/bash

pihole: ## Open Pi-hole web interface
	@echo "🌐 Pi-hole Web Interface: http://localhost:8080/admin"
	@echo "   Password: (from PIHOLE_PASSWORD in .env)"

ipsets: ## Show IP sets statistics
	@docker exec wireguard-gateway ipset list uk_ips | head -20
	@echo ""
	@docker exec wireguard-gateway ipset list fr_ips | head -20

routes: ## Show routing tables
	@echo "UK VPN Routing Table:"
	@docker exec wireguard-gateway ip route show table uk_vpn
	@echo ""
	@echo "France VPN Routing Table:"
	@docker exec wireguard-gateway ip route show table fr_vpn

rules: ## Show policy routing rules
	@docker exec wireguard-gateway ip rule show

iptables: ## Show iptables rules (mangle table)
	@docker exec wireguard-gateway iptables -t mangle -L -v -n

traffic: ## Show traffic statistics
	@docker exec wireguard-gateway iptables -t mangle -L PREROUTING -v -n | grep -E "MARK|Chain"

clean: ## Stop services and remove volumes
	@echo "⚠️  This will delete all data including WireGuard configs!"
	@read -p "Are you sure? (y/N) " confirm && [ "$$confirm" = "y" ] || exit 1
	docker compose down -v
	@echo "✅ Cleaned up"

backup: ## Backup WireGuard configurations
	@echo "💾 Backing up configurations..."
	@mkdir -p backups
	@tar -czf backups/vpn-gateway-backup-$(shell date +%Y%m%d-%H%M%S).tar.gz config/
	@echo "✅ Backup created in backups/"

add-peer: ## Add a new WireGuard peer
	@read -p "Enter peer name: " peer; \
	echo "Adding peer: $$peer"; \
	docker exec wireguard-gateway wg-quick down wg0 || true; \
	PEERS=$$(grep PEERS .env | cut -d= -f2); \
	sed -i "s/PEERS=.*/PEERS=$$PEERS,$$peer/" .env; \
	docker compose up -d wireguard; \
	echo "✅ Peer added. Run 'make qr' to see the new QR code"

