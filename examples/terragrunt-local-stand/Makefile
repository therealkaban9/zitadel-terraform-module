.PHONY: all up get-org-id plan apply destroy reset down logs logs-zitadel help

DC      := docker compose
TG      := terragrunt
TIMEOUT := 120

## all: Полный прогон: up → get-org-id → apply
all: up get-org-id apply

## up: Запустить PostgreSQL, Zitadel и Vault и дождаться готовности
up:
	@rm -rf zitadel-keys && mkdir -p zitadel-keys && chmod 777 zitadel-keys
	$(DC) up -d
	@echo "Ожидание Zitadel (до $(TIMEOUT)с)..."
	@elapsed=0; \
	until curl -sf http://localhost:8081/debug/healthz > /dev/null 2>&1; do \
		if [ $$elapsed -ge $(TIMEOUT) ]; then \
			echo "Zitadel не запустился за $(TIMEOUT)с. Проверьте: make logs"; \
			exit 1; \
		fi; \
		sleep 3; \
		elapsed=$$((elapsed + 3)); \
		echo "  ... $$elapsed/$(TIMEOUT)с"; \
	done
	@echo ""
	@echo "┌─────────────────────────────────────────────────────────────────┐"
	@echo "│                     LOCAL STAND — READY                        │"
	@echo "├──────────────┬──────────────────────────────────────────────────┤"
	@echo "│ Zitadel UI   │ http://localhost:8081/ui/console                 │"
	@echo "│ Zitadel OIDC │ http://localhost:8081/.well-known/openid-config  │"
	@echo "│ Login        │ admin@localhost / Password1!                     │"
	@echo "├──────────────┼──────────────────────────────────────────────────┤"
	@echo "│ Vault UI     │ http://localhost:8200/ui                         │"
	@echo "│ Vault login  │ Method: Username  admin / admin                  │"
	@echo "│ Vault token  │ local-dev-root-token                             │"
	@echo "│ KV path      │ local/zitadel/...                                │"
	@echo "└──────────────┴──────────────────────────────────────────────────┘"
	@echo ""

## get-org-id: Получить org_id из Zitadel и записать в config.yaml
get-org-id:
	@echo "Получение org_id из Zitadel..."
	@if [ ! -f terraform-sa.json ]; then \
		if [ -f zitadel-keys/terraform-sa.json ]; then \
			cp zitadel-keys/terraform-sa.json terraform-sa.json; \
			echo "  terraform-sa.json скопирован из zitadel-keys/"; \
		else \
			echo "ERROR: terraform-sa.json не найден."; \
			echo "  Вариант 1 (авто): make up генерирует ключ в zitadel-keys/terraform-sa.json"; \
			echo "  Вариант 2 (вручную): Zitadel UI → Users → terraform-sa → Keys → New → JSON"; \
			exit 1; \
		fi; \
	fi
	@ORG_ID=$$(python3 scripts/get_org_id.py 2>&1); \
	if echo "$$ORG_ID" | grep -q "^ERROR"; then \
		echo "$$ORG_ID"; \
		exit 1; \
	fi; \
	sed -i.bak "s/^org_id:.*/org_id: \"$$ORG_ID\"/" config.yaml && rm -f config.yaml.bak; \
	echo "org_id = $$ORG_ID (записан в config.yaml)"

## plan: terragrunt plan
plan:
	$(TG) plan

## apply: terragrunt apply (без подтверждения)
apply:
	$(TG) apply -auto-approve

## destroy: Удалить terraform-ресурсы
destroy:
	$(TG) destroy -auto-approve

## down: Остановить и удалить docker-контейнеры, volumes и zitadel-keys
down:
	$(DC) down -v
	@rm -rf zitadel-keys terraform-sa.json

## reset: Полная очистка: destroy terraform + down docker
reset: destroy down

## logs: Логи всех сервисов
logs:
	$(DC) logs -f

## logs-zitadel: Только логи Zitadel
logs-zitadel:
	$(DC) logs -f zitadel

## help: Список доступных команд
help:
	@grep -E '^##' Makefile | sed 's/## /  /'
