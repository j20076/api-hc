CHART     := everai-api
RELEASE   := everai-api
NS_NONPROD := nonprod
NS_PROD    := production
PROD_VALUES := environments/production.yaml

.PHONY: help lint test template template-prod install install-prod upgrade upgrade-prod uninstall uninstall-prod status

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*##' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-20s %s\n", $$1, $$2}'

# --- Validation ---

lint: ## Lint chart with default and production values
	helm lint $(CHART)/
	helm lint $(CHART)/ -f $(PROD_VALUES)

test: ## Run all Helm unit tests
	helm unittest $(CHART)/

template: ## Render templates (non-production)
	helm template $(RELEASE) $(CHART)/

template-prod: ## Render templates (production)
	helm template $(RELEASE) $(CHART)/ -f $(PROD_VALUES)

# --- Non-production ---

install: ## Install chart in non-production namespace
	helm install $(RELEASE) $(CHART)/ -n $(NS_NONPROD) --create-namespace

upgrade: ## Upgrade release in non-production namespace
	helm upgrade $(RELEASE) $(CHART)/ -n $(NS_NONPROD)

uninstall: ## Uninstall release from non-production namespace
	helm uninstall $(RELEASE) -n $(NS_NONPROD)

# --- Production ---

install-prod: ## Install chart in production namespace
	helm install $(RELEASE) $(CHART)/ -f $(PROD_VALUES) -n $(NS_PROD) --create-namespace

upgrade-prod: ## Upgrade release in production namespace
	helm upgrade $(RELEASE) $(CHART)/ -f $(PROD_VALUES) -n $(NS_PROD)

uninstall-prod: ## Uninstall release from production namespace
	helm uninstall $(RELEASE) -n $(NS_PROD)

# --- Info ---

status: ## Show release status across namespaces
	@echo "=== Non-production ===" && helm status $(RELEASE) -n $(NS_NONPROD) 2>/dev/null || echo "  Not installed"
	@echo "=== Production ===" && helm status $(RELEASE) -n $(NS_PROD) 2>/dev/null || echo "  Not installed"
