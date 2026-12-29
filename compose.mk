NESTOR_DOCKER_COMPOSE ?= docker compose \
    -f $(CURDIR)/docker-compose.yml \
    -f $(CURDIR)/docker-compose-dev.yml

export NESTOR_SSH_BRIDGE ?= false

ifeq ($(NESTOR_SSH_BRIDGE),true)
ifeq ($(findstring ssh-bridge/docker-compose.host.yml,$(NESTOR_DOCKER_COMPOSE)),)
export NESTOR_SSH_BRIDGE_IMAGE ?= $(VEGITO_DOCKER_PUBLIC_REPOSITORY)/vegito-docker-over-ssh-bridge:server-nodejs-v0.0.2
NESTOR_DOCKER_COMPOSE += -f $(CURDIR)/ssh-bridge/docker-compose.host.yml
endif
endif

# The launcher also selects this override when invoked without Make.
export NESTOR_GPU_MODE ?= none
export NESTOR_CDI_PROVISION ?= true

ifeq ($(NESTOR_GPU_MODE),nvidia)
ifeq ($(findstring docker-compose-nvidia.yml,$(NESTOR_DOCKER_COMPOSE)),)
NESTOR_DOCKER_COMPOSE += -f $(CURDIR)/docker-compose-nvidia.yml
endif
else ifeq ($(NESTOR_GPU_MODE),cdi-dind)
ifeq ($(findstring docker-compose-cdi.yml,$(NESTOR_DOCKER_COMPOSE)),)
NESTOR_DOCKER_COMPOSE += -f $(CURDIR)/docker-compose-cdi.yml
endif
else ifneq ($(NESTOR_GPU_MODE),none)
$(error Invalid NESTOR_GPU_MODE: $(NESTOR_GPU_MODE))
endif

NESTOR_DOCKER_COMPOSE_SERVICES ?= nestor 

nestor-container-config-show:
	@echo "⚠️  Showing full resolved Compose configuration (may contain secrets)" >&2
	@bash $(CURDIR)/docker-compose-up.sh --config
.PHONY: nestor-container-config-show

nestor-container-config-check:
	@echo "📦 Validating container configuration..."
	@bash $(CURDIR)/docker-compose-up.sh --config --quiet
.PHONY: nestor-container-config-check

NESTOR_CONTAINER_EXEC ?= $(NESTOR_DOCKER_COMPOSE) exec nestor

$(NESTOR_DOCKER_COMPOSE_SERVICES):
	@echo "⬆︎ Bringing up container for $(@:%=%)..."
	@$(MAKE) $(@:%=%-container-up)
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-rm): 
	@echo "🗑️  Removing container for $(@:%-container-rm=%)..."
	@$(MAKE) $(@:%-rm=%-stop)
	@$(NESTOR_DOCKER_COMPOSE) rm -f $(@:%-container-rm=%)
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-rm)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-start):
	@echo "▶️ Starting $(@:%-container-start=%)..."
	@-$(NESTOR_DOCKER_COMPOSE) start $(@:%-container-start=%) 2>/dev/null
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-start)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-stop):
	@echo "🛑 Stopping $(@:%-container-stop=%)..."
	@-$(NESTOR_DOCKER_COMPOSE) stop $(@:%-container-stop=%) 2>/dev/null
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-stop)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-logs):
	@echo "🗒️ Showing logs for $(@:%-container-logs=%)..."
	@$(NESTOR_DOCKER_COMPOSE) logs $(@:%-container-logs=%)
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-logs)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-logs-f):
	@echo "📝 Following logs for $(@:%-container-logs-f=%)..."
	@$(NESTOR_DOCKER_COMPOSE) logs --follow $(@:%-container-logs-f=%)
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-logs-f)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-sh):
	@echo "💻 Opening bash shell for $(@:%-container-sh=%)..."
	@$(NESTOR_DOCKER_COMPOSE) exec $(@:%-container-sh=%) bash
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-container-sh)

$(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-image-pull):
	@echo "⬇︎ Pulling image for $(@:%-image-pull=%)..."
	@$(NESTOR_DOCKER_COMPOSE) pull $(@:%-image-pull=%)
.PHONY: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-image-pull)

vegito-docker-compose-images-pull: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-image-pull)
.PHONY: vegito-docker-compose-images-pull

vegito-docker-compose-images-pull-parallel: 
	@echo "⬇︎ Pulling all local docker compose images..."
	@$(MAKE) -j vegito-docker-compose-images-pull
.PHONY: vegito-docker-compose-images-pull-parallel

vegito-docker-compose-images-pull: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-image-pull)
.PHONY: vegito-docker-compose-images-pull

vegito-docker-compose-images-push: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=%-image-push) nestor-dev-docker-image-push
.PHONY: vegito-docker-compose-images-push

vegito-docker-compose-network-rm-dev: 
	@echo "🗑️  Removing the docker network used"
	@-docker network rm $(COMPOSE_PROJECT_NAME)_dev
.PHONY: vegito-docker-compose-network-rm-dev

nestor-containers-up: $(NESTOR_DOCKER_COMPOSE_SERVICES)
.PHONY: nestor-containers-up

nestor-containers-rm: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=nestor-%-container-rm)
.PHONY: nestor-containers-rm

nestor-containers-logs: $(NESTOR_DOCKER_COMPOSE_SERVICES:%=nestor-%-container-logs)
.PHONY: nestor-containers-logs

