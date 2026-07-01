VEGITO_AI_NESTOR_DOCKER_COMPOSE ?= docker compose \
    -f $(CURDIR)/docker-compose.yml

VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES ?= nestor 

vegito-ai-nestor-container-config-show:
	@echo "📦 Showing container configuration..."
	$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) config
.PHONY: vegito-ai-nestor-container-config-show

VEGITO_AI_NESTOR_CONTAINER_EXEC ?= $(VEGITO_AI_NESTOR_DOCKER_COMPOSE) exec nestor

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES):
	@echo "⬆︎ Bringing up container for $(@:%=%)..."
	@$(MAKE) $(@:%=vegito-ai-%-container-up)
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-rm): 
	@echo "🗑️  Removing container for $(@:vegito-ai-%-container-rm=%)..."
	@$(MAKE) $(@:%-rm=%-stop)
	@$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) rm -f $(@:vegito-ai-%-container-rm=%)
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-rm)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-start):
	@echo "▶️ Starting $(@:vegito-ai-%-container-start=%)..."
	@-$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) start $(@:vegito-ai-%-container-start=%) 2>/dev/null
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-start)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-stop):
	@echo "🛑 Stopping $(@:vegito-ai-%-container-stop=%)..."
	@-$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) stop $(@:vegito-ai-%-container-stop=%) 2>/dev/null
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-stop)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-logs):
	@echo "🗒️ Showing logs for $(@:vegito-ai-%-container-logs=%)..."
	@$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) logs $(@:vegito-ai-%-container-logs=%)
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-logs)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-logs-f):
	@echo "📝 Following logs for $(@:vegito-ai-%-container-logs-f=%)..."
	@$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) logs --follow $(@:vegito-ai-%-container-logs-f=%)
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-logs-f)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-sh):
	@echo "💻 Opening bash shell for $(@:vegito-ai-%-container-sh=%)..."
	@$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) exec $(@:vegito-ai-%-container-sh=%) bash
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-container-sh)

$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-image-pull):
	@echo "⬇︎ Pulling image for $(@:vegito-ai-%-image-pull=%)..."
	@$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) pull $(@:vegito-ai-%-image-pull=%)
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-image-pull)

vegito-ai-nestor-docker-images-pull: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-%-image-pull) vegito-ai-nestor-dev-container-image-pull
.PHONY: vegito-ai-nestor-docker-images-pull

vegito-ai-nestor-docker-compose-images-pull: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-nestor-%-image-pull)
.PHONY: vegito-ai-nestor-docker-compose-images-pull

vegito-ai-nestor-docker-compose-images-pull-parallel: 
	@echo "⬇︎ Pulling all local docker compose images..."
	@$(MAKE) -j vegito-ai-nestor-docker-compose-images-pull
.PHONY: vegito-ai-nestor-docker-compose-images-pull-parallel

vegito-ai-nestor-docker-compose-images-pull: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-nestor-%-image-pull)
.PHONY: vegito-ai-nestor-docker-compose-images-pull

vegito-ai-nestor-docker-compose-images-push: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-nestor-%-image-push) vegito-ai-nestor-dev-container-image-push
.PHONY: vegito-ai-nestor-docker-compose-images-push

vegito-ai-nestor-docker-compose-network-rm-dev: 
	@echo "🗑️  Removing the docker network used"
	@-docker network rm $(COMPOSE_PROJECT_NAME)_dev
.PHONY: vegito-ai-nestor-docker-compose-network-rm-dev

vegito-ai-nestor-dev-images-pull: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-nestor-%-image-pull)
.PHONY: vegito-ai-nestor-dev-images-pull

vegito-ai-nestor-containers-up: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES)
.PHONY: vegito-ai-nestor-containers-up

vegito-ai-nestor-containers-rm: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-nestor-%-container-rm)
.PHONY: vegito-ai-nestor-containers-rm

vegito-ai-nestor-containers-logs: $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES:%=vegito-ai-nestor-%-container-logs)
.PHONY: vegito-ai-nestor-containers-logs

