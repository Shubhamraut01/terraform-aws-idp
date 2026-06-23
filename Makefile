# Makefile — friendly shortcuts for common Terraform workflows.
# Run `make help` to see everything. The DIR variable targets a specific
# environment, e.g.  `make plan DIR=environments/dev`.

DIR ?= environments/dev

.DEFAULT_GOAL := help

.PHONY: help
help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

.PHONY: fmt
fmt: ## Rewrite all .tf files into canonical format
	terraform fmt -recursive

.PHONY: fmt-check
fmt-check: ## Check formatting without changing files (used in CI)
	terraform fmt -recursive -check -diff

.PHONY: validate
validate: ## Validate the configuration in DIR
	cd $(DIR) && terraform init -backend=false && terraform validate

.PHONY: lint
lint: ## Run tflint across the repo (requires tflint)
	tflint --recursive

.PHONY: security
security: ## Run checkov security/policy scan (requires checkov)
	checkov -d . --quiet --compact

.PHONY: plan
plan: ## Show the execution plan for DIR
	cd $(DIR) && terraform init && terraform plan

.PHONY: apply
apply: ## Apply changes in DIR
	cd $(DIR) && terraform init && terraform apply

.PHONY: destroy
destroy: ## Destroy all resources in DIR (careful!)
	cd $(DIR) && terraform destroy

.PHONY: check
check: fmt-check validate lint security ## Run all read-only checks (great pre-commit)
