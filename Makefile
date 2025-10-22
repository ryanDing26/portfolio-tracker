# Makefile for Portfolio Tracker

.PHONY: help build run test deploy clean

# Variables
DOCKER_COMPOSE = docker-compose
TERRAFORM = terraform
AWS_REGION = us-east-1
ECR_REGISTRY = your-account-id.dkr.ecr.$(AWS_REGION).amazonaws.com
IMAGE_TAG = latest

# Colors for output
RED = \033[0;31m
GREEN = \033[0;32m
YELLOW = \033[0;33m
NC = \033[0m # No Color

help: ## Show this help message
	@echo "$(GREEN)Portfolio Tracker - Development Commands$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "$(YELLOW)%-20s$(NC) %s\n", $$1, $$2}'

# Development Commands
install: ## Install all dependencies
	@echo "$(GREEN)Installing backend dependencies...$(NC)"
	cd backend && go mod download
	@echo "$(GREEN)Installing frontend dependencies...$(NC)"
	cd frontend && npm install
	@echo "$(GREEN)Dependencies installed!$(NC)"

run: ## Run the application locally with Docker Compose
	@echo "$(GREEN)Starting Portfolio Tracker...$(NC)"
	$(DOCKER_COMPOSE) up

run-dev: ## Run in development mode with hot reload
	@echo "$(GREEN)Starting in development mode...$(NC)"
	$(DOCKER_COMPOSE) -f docker-compose.yml -f docker-compose.dev.yml up

build: ## Build Docker images
	@echo "$(GREEN)Building Docker images...$(NC)"
	$(DOCKER_COMPOSE) build

test: ## Run tests
	@echo "$(GREEN)Running backend tests...$(NC)"
	cd backend && go test ./... -v
	@echo "$(GREEN)Running frontend tests...$(NC)"
	cd frontend && npm test

lint: ## Run linters
	@echo "$(GREEN)Linting backend code...$(NC)"
	cd backend && golangci-lint run
	@echo "$(GREEN)Linting frontend code...$(NC)"
	cd frontend && npm run lint

# Database Commands
db-migrate: ## Run database migrations
	@echo "$(GREEN)Running database migrations...$(NC)"
	$(DOCKER_COMPOSE) exec postgres psql -U portfolio_user -d portfolio_tracker -f /docker-entrypoint-initdb.d/init.sql

db-backup: ## Backup database
	@echo "$(GREEN)Backing up database...$(NC)"
	$(DOCKER_COMPOSE) exec postgres pg_dump -U portfolio_user portfolio_tracker > backup_$(shell date +%Y%m%d_%H%M%S).sql
	@echo "$(GREEN)Database backed up successfully!$(NC)"

db-restore: ## Restore database from backup (usage: make db-restore FILE=backup.sql)
	@echo "$(GREEN)Restoring database from $(FILE)...$(NC)"
	$(DOCKER_COMPOSE) exec -T postgres psql -U portfolio_user portfolio_tracker < $(FILE)

# AWS Deployment Commands
aws-login: ## Login to AWS ECR
	@echo "$(GREEN)Logging in to AWS ECR...$(NC)"
	aws ecr get-login-password --region $(AWS_REGION) | docker login --username AWS --password-stdin $(ECR_REGISTRY)

deploy-backend: aws-login ## Deploy backend to AWS
	@echo "$(GREEN)Building and pushing backend image...$(NC)"
	docker build -t portfolio-tracker-backend ./backend
	docker tag portfolio-tracker-backend:latest $(ECR_REGISTRY)/portfolio-tracker:backend-$(IMAGE_TAG)
	docker push $(ECR_REGISTRY)/portfolio-tracker:backend-$(IMAGE_TAG)

deploy-frontend: aws-login ## Deploy frontend to AWS
	@echo "$(GREEN)Building and pushing frontend image...$(NC)"
	docker build -t portfolio-tracker-frontend ./frontend
	docker tag portfolio-tracker-frontend:latest $(ECR_REGISTRY)/portfolio-tracker:frontend-$(IMAGE_TAG)
	docker push $(ECR_REGISTRY)/portfolio-tracker:frontend-$(IMAGE_TAG)

deploy: deploy-backend deploy-frontend ## Deploy both backend and frontend to AWS
	@echo "$(GREEN)Updating ECS service...$(NC)"
	aws ecs update-service --cluster portfolio-tracker-cluster --service portfolio-tracker-service --force-new-deployment
	@echo "$(GREEN)Deployment completed!$(NC)"

# Infrastructure Commands
infra-plan: ## Plan infrastructure changes with Terraform
	@echo "$(GREEN)Planning infrastructure changes...$(NC)"
	cd terraform && $(TERRAFORM) plan

infra-apply: ## Apply infrastructure changes with Terraform
	@echo "$(GREEN)Applying infrastructure changes...$(NC)"
	cd terraform && $(TERRAFORM) apply

infra-destroy: ## Destroy infrastructure (WARNING: This will delete all resources)
	@echo "$(RED)WARNING: This will destroy all infrastructure!$(NC)"
	@echo "Press Ctrl+C to cancel, or Enter to continue..."
	@read confirm
	cd terraform && $(TERRAFORM) destroy

# Monitoring Commands
logs: ## View application logs
	$(DOCKER_COMPOSE) logs -f

logs-backend: ## View backend logs
	$(DOCKER_COMPOSE) logs -f backend

logs-frontend: ## View frontend logs
	$(DOCKER_COMPOSE) logs -f frontend

monitor: ## Open monitoring dashboard
	@echo "$(GREEN)Opening monitoring dashboards...$(NC)"
	open http://localhost:3000
	open http://localhost:8080/api/health

# Utility Commands
clean: ## Clean up Docker resources
	@echo "$(YELLOW)Cleaning up Docker resources...$(NC)"
	$(DOCKER_COMPOSE) down -v
	docker system prune -f
	@echo "$(GREEN)Cleanup completed!$(NC)"

reset: clean ## Reset everything (containers, volumes, images)
	@echo "$(RED)Removing all project images...$(NC)"
	docker rmi $$(docker images -q portfolio-tracker*) 2>/dev/null || true
	@echo "$(GREEN)Reset completed!$(NC)"

setup: install build db-migrate ## Complete setup for new developers
	@echo "$(GREEN)Setup completed! Run 'make run' to start the application.$(NC)"

# Performance Testing
load-test: ## Run load tests
	@echo "$(GREEN)Running load tests...$(NC)"
	cd tests && k6 run load-test.js

benchmark: ## Run performance benchmarks
	@echo "$(GREEN)Running performance benchmarks...$(NC)"
	cd backend && go test -bench=. -benchmem ./...

# Security Commands
security-scan: ## Run security scan on dependencies
	@echo "$(GREEN)Scanning for security vulnerabilities...$(NC)"
	cd backend && gosec ./...
	cd frontend && npm audit

update-deps: ## Update all dependencies
	@echo "$(GREEN)Updating backend dependencies...$(NC)"
	cd backend && go get -u ./... && go mod tidy
	@echo "$(GREEN)Updating frontend dependencies...$(NC)"
	cd frontend && npm update

# Documentation
docs: ## Generate documentation
	@echo "$(GREEN)Generating API documentation...$(NC)"
	cd backend && godoc -http=:6060 &
	@echo "$(GREEN)Documentation available at http://localhost:6060$(NC)"

# Environment Setup
env-example: ## Create example environment file
	@echo "$(GREEN)Creating .env.example file...$(NC)"
	@echo "# Ethereum RPC URL (get from Infura or Alchemy)" > .env.example
	@echo "ETH_RPC_URL=https://mainnet.infura.io/v3/YOUR_API_KEY" >> .env.example
	@echo "" >> .env.example
	@echo "# Database Configuration" >> .env.example
	@echo "DATABASE_URL=postgres://portfolio_user:portfolio_pass@localhost:5432/portfolio_tracker" >> .env.example
	@echo "" >> .env.example
	@echo "# Redis Configuration" >> .env.example
	@echo "REDIS_URL=localhost:6379" >> .env.example
	@echo "REDIS_PASSWORD=" >> .env.example
	@echo "" >> .env.example
	@echo "# AWS Configuration (for deployment)" >> .env.example
	@echo "AWS_REGION=us-east-1" >> .env.example
	@echo "AWS_ACCESS_KEY_ID=your_access_key" >> .env.example
	@echo "AWS_SECRET_ACCESS_KEY=your_secret_key" >> .env.example
	@echo "" >> .env.example
	@echo "# Application Port" >> .env.example
	@echo "PORT=8080" >> .env.example
	@echo "$(GREEN).env.example created!$(NC)"

# Quick Commands for Demo
demo: ## Run a quick demo (setup + run)
	@echo "$(GREEN)Setting up demo environment...$(NC)"
	make setup
	@echo "$(GREEN)Starting application...$(NC)"
	make run

status: ## Check status of all services
	@echo "$(GREEN)Checking service status...$(NC)"
	$(DOCKER_COMPOSE) ps
	@echo ""
	@echo "$(GREEN)Health check:$(NC)"
	@curl -s http://localhost:8080/api/health | jq . || echo "Backend not running"
	@echo ""
	@echo "$(GREEN)Redis status:$(NC)"
	@docker exec portfolio-tracker-redis-1 redis-cli ping || echo "Redis not running"
	@echo ""
	@echo "$(GREEN)PostgreSQL status:$(NC)"
	@docker exec portfolio-tracker-postgres-1 pg_isready || echo "PostgreSQL not running"

# Version Management
version: ## Show current version
	@echo "$(GREEN)Portfolio Tracker Version:$(NC)"
	@cat VERSION 2>/dev/null || echo "1.0.0"

bump-version: ## Bump version (usage: make bump-version TYPE=patch|minor|major)
	@echo "$(GREEN)Bumping version...$(NC)"
	@./scripts/bump-version.sh $(TYPE)

# Default target
all: help