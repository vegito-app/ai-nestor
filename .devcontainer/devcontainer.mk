VEGITO_AI_NESTOR_DEVCONTAINER_DOCKER_COMPOSE_VSCODE ?= $(VEGITO_AI_NESTOR_DOCKER_COMPOSE) \
	-f $(CURDIR)/.devcontainer/docker-compose-vscode.yml

# 	-f $(CURDIR)/.devcontainer/docker-compose.yml \
# gcloud-auth-serviceaccount-activate \

devcontainer-vscode: \
ensure-vscode-store-volume \
vegito-docker-login
	@echo "🟢 Starting Devcontainer VSCode..."
	VEGITO_AI_NESTOR_DOCKER_COMPOSE="$(VEGITO_AI_NESTOR_DOCKER_COMPOSE)" \
	  $(MAKE) vegito-ai-nestor-container-config-show dev
	@echo "🟢 Devcontainer VSCode is up and running."
.PHONY: devcontainer-vscode

ensure-vscode-store-volume:
	@docker volume inspect vscode-store > /dev/null 2>&1 || docker volume create vscode-store
	@echo "✅ Ensured VSCode store volume exists."
.PHONY: ensure-vscode-store-volume

VEGITO_AI_NESTOR_DOCKER_COMPOSE_CODESPACES ?= $(VEGITO_AI_NESTOR_DEVCONTAINER_DOCKER_COMPOSE_VSCODE) \
	-f $(CURDIR)/.devcontainer/docker-compose.yml \
	-f $(CURDIR)/.devcontainer/docker-compose-vscode-codespaces.yml

# gcloud-auth-serviceaccount-activate \

devcontainer-vscode-github-codespaces: \
vegito-docker-login
	@echo "🟢 Starting Github Codespaces VSCode environment..."
	@VEGITO_AI_NESTOR_DEVCONTAINER_DOCKER_COMPOSE_VSCODE="$(VEGITO_AI_NESTOR_DOCKER_COMPOSE_CODESPACES)" \
	  $(MAKE) dev
	@echo "🟢 Github Codespaces VSCode environment is up and running."
.PHONY: devcontainer-vscode-github-codespaces

vegito-docker-buildx-setup-github-codespaces:
	@-docker buildx inspect $(VEGITO_AI_NESTOR_DOCKER_BUILDX_NAME) >/dev/null 2>&1 || \
	-docker buildx create \
	  --name $(VEGITO_AI_NESTOR_DOCKER_BUILDX_NAME) \
	  --driver docker-container \
	  --platform linux/amd64 \
	  --driver-opt env.BUILDKIT_STEP_LOG_MAX_SIZE=10485760 \
	  --driver-opt env.BUILDKIT_STEP_LOG_MAX_SPEED=1048576 \
	  --use
	@-docker buildx inspect --bootstrap
.PHONY: vegito-docker-buildx-setup-github-codespaces

VEGITO_AI_NESTOR_DEVCONTAINERS_DOCKER_COMPOSE_SERVICES ?= $(VEGITO_AI_NESTOR_DOCKER_COMPOSE_SERVICES)

$(VEGITO_AI_NESTOR_DEVCONTAINERS_DOCKER_COMPOSE_SERVICES:%=devcontainer-vscode-%): vegito-docker-login
	@echo "🟢 Starting $(@:devcontainer-vscode-%=%) for vscode-server ..."
	VEGITO_AI_NESTOR_DOCKER_COMPOSE="$(VEGITO_AI_NESTOR_DEVCONTAINER_DOCKER_COMPOSE_VSCODE)" \
	  $(MAKE) vegito-ai-nestor-container-config-show $(@:devcontainer-vscode-%=%)
	@echo "🟢 $(@:devcontainer-vscode-%=%) for vscode-server is up and running."
.PHONY: $(VEGITO_AI_NESTOR_DEVCONTAINERS_DOCKER_COMPOSE_SERVICES:%=devcontainer-vscode-%)
