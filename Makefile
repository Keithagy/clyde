# Makefile for Clyde - Todo Manager
# Provides containerized testing to avoid interfering with personal data

# Variables
IMAGE_NAME := clyde-test
CONTAINER_NAME := clyde-test-container
BINARY_NAME := clyde

# Default target
.DEFAULT_GOAL := help

# Help target
.PHONY: help
help: ## Display this help message
	@echo "Clyde - Todo Manager Development"
	@echo "================================"
	@echo
	@echo "Available targets:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-20s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo
	@echo "Containerized testing prevents interference with your personal ~/.clyde/ data"

# Build targets
.PHONY: build
build: ## Build the Clyde binary locally
	go build -o $(BINARY_NAME) .

.PHONY: clean
clean: ## Clean up local build artifacts
	rm -f $(BINARY_NAME)
	go clean

# Docker targets
.PHONY: docker-build
docker-build: ## Build the Docker testing image
	docker build -t $(IMAGE_NAME) .

.PHONY: docker-clean
docker-clean: ## Remove Docker containers and images
	-docker rm -f $(CONTAINER_NAME) 2>/dev/null
	-docker rmi $(IMAGE_NAME) 2>/dev/null

# Testing targets (containerized)
.PHONY: test
test: docker-build ## Run comprehensive test suite in container
	@echo "Running comprehensive test suite in isolated container..."
	docker run --rm --name $(CONTAINER_NAME) $(IMAGE_NAME) ./test.sh

.PHONY: test-quick
test-quick: docker-build ## Run quick test suite in container
	@echo "Running quick test suite in isolated container..."
	docker run --rm --name $(CONTAINER_NAME) $(IMAGE_NAME) ./quick-test.sh

.PHONY: test-shell
test-shell: docker-build ## Get an interactive shell in test container
	@echo "Opening interactive shell in test container..."
	@echo "Your personal ~/.clyde/ data is safe - this is isolated!"
	docker run --rm -it --name $(CONTAINER_NAME) $(IMAGE_NAME) /bin/bash

.PHONY: test-manual
test-manual: docker-build ## Run container for manual testing
	@echo "Manual testing environment (isolated from your personal data):"
	@echo "Available commands: ./clyde next, ./clyde later, ./clyde show, ./clyde done, ./clyde clear"
	docker run --rm -it --name $(CONTAINER_NAME) $(IMAGE_NAME) /bin/bash -c '\
		echo "=== Clyde Testing Environment ==="; \
		echo "Try: ./clyde next \"test task\""; \
		echo "Try: ./clyde show"; \
		echo "Try: ./clyde clear --force"; \
		echo; \
		exec /bin/bash'

# Development targets
.PHONY: dev-setup
dev-setup: ## Set up development environment
	go mod download
	go mod verify

.PHONY: dev-test
dev-test: build ## Run a safe local test (uses temporary data)
	@echo "Running local test with temporary data..."
	@echo "Backing up personal data if it exists..."
	@if [ -d ~/.clyde ]; then mv ~/.clyde ~/.clyde.backup.$$(date +%s); fi
	@./quick-test.sh || true
	@echo "Restoring personal data if backup exists..."
	@if ls ~/.clyde.backup.* 1> /dev/null 2>&1; then \
		rm -rf ~/.clyde; \
		mv ~/.clyde.backup.* ~/.clyde 2>/dev/null || true; \
		echo "Personal data restored"; \
	fi

# Installation targets
.PHONY: install
install: build ## Install Clyde binary to system PATH
	@echo "Installing $(BINARY_NAME) to /usr/local/bin/..."
	@sudo cp $(BINARY_NAME) /usr/local/bin/
	@echo "Clyde installed successfully!"
	@echo "You can now run: clyde --help"

.PHONY: uninstall
uninstall: ## Remove Clyde binary from system PATH
	@echo "Removing $(BINARY_NAME) from /usr/local/bin/..."
	@sudo rm -f /usr/local/bin/$(BINARY_NAME)
	@echo "Clyde uninstalled successfully!"

# Data management (BE CAREFUL!)
.PHONY: backup-data
backup-data: ## Backup your personal Clyde data
	@if [ -d ~/.clyde ]; then \
		backup_name=~/.clyde.backup.$$(date +%Y%m%d_%H%M%S); \
		cp -r ~/.clyde "$$backup_name"; \
		echo "Data backed up to: $$backup_name"; \
	else \
		echo "No Clyde data found to backup"; \
	fi

.PHONY: restore-data
restore-data: ## Restore Clyde data from most recent backup
	@if ls ~/.clyde.backup.* 1> /dev/null 2>&1; then \
		latest_backup=$$(ls -t ~/.clyde.backup.* | head -1); \
		echo "Restoring from: $$latest_backup"; \
		rm -rf ~/.clyde; \
		cp -r "$$latest_backup" ~/.clyde; \
		echo "Data restored successfully"; \
	else \
		echo "No backup found to restore"; \
	fi

# Maintenance targets
.PHONY: deps-update
deps-update: ## Update Go dependencies
	go get -u ./...
	go mod tidy

.PHONY: lint
lint: ## Run linting (requires golangci-lint)
	golangci-lint run

.PHONY: format
format: ## Format Go code
	go fmt ./...

# Release targets
.PHONY: build-release
build-release: clean ## Build release binaries for multiple platforms
	@echo "Building release binaries..."
	@mkdir -p dist
	GOOS=linux GOARCH=amd64 go build -o dist/$(BINARY_NAME)-linux-amd64 .
	GOOS=darwin GOARCH=amd64 go build -o dist/$(BINARY_NAME)-darwin-amd64 .
	GOOS=darwin GOARCH=arm64 go build -o dist/$(BINARY_NAME)-darwin-arm64 .
	GOOS=windows GOARCH=amd64 go build -o dist/$(BINARY_NAME)-windows-amd64.exe .
	@echo "Release binaries built in dist/"

# Additional convenience targets
.PHONY: dev
dev: build test-quick ## Quick development cycle: build and test locally

.PHONY: dev-safe
dev-safe: docker-build test-quick ## Safe development cycle: containerized build and test

.PHONY: check-env
check-env: ## Check if development environment is ready
	@echo "Checking development environment..."
	@command -v go >/dev/null 2>&1 || (echo "❌ Go not installed" && exit 1)
	@command -v docker >/dev/null 2>&1 || (echo "❌ Docker not installed" && exit 1)
	@go version
	@docker --version
	@echo "✅ Environment ready for development"

.PHONY: version
version: build ## Show version information
	@echo "Clyde Todo Manager"
	@echo "=================="
	@./$(BINARY_NAME) --version 2>/dev/null || echo "Version: development build"
	@echo "Go version: $$(go version)"
	@echo "Binary: $$(file ./$(BINARY_NAME) 2>/dev/null || echo 'not built')"

.PHONY: clean-all
clean-all: clean docker-clean ## Clean everything (local build + Docker)

.PHONY: validate
validate: check-env format lint test ## Full validation: environment, format, lint, test



# Convenience targets
.PHONY: all
all: clean build test ## Clean, build, and test

.PHONY: ci
ci: dev-setup build test lint ## Full CI pipeline (setup, build, test, lint)
