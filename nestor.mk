export NESTOR_DIR ?= $(CURDIR)

NESTOR_DOCKER_IMAGES_BASE ?= vegito-ai-nestor

NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME ?= $(VEGITO_DOCKER_PUBLIC_REPOSITORY)/$(NESTOR_DOCKER_IMAGES_BASE)

export NESTOR_PUBLIC_REPOSITORY ?= $(VEGITO_DOCKER_PUBLIC_REPOSITORY)
export NESTOR_CACHE_REPOSITORY  ?= $(VEGITO_DOCKER_CACHE_REPOSITORY)

nestor-container-up: nestor-container-rm nestor-ai-network-ensure
	@$(NESTOR_DIR)/docker-compose-up.sh
	@$(NESTOR_DOCKER_COMPOSE) logs nestor
	@echo
	@echo Started Androïd studio display: 
	@echo Run "'make $(@:%-up=%-logs)'" to retrieve more logs
.PHONY: nestor-container-up

# Resolve .env and exported variables with the same interpolation as Compose.
nestor-ai-network-ensure:
	@network=$$(docker compose -f "$(NESTOR_DIR)/docker-compose.yml" config --format json | \
		jq -er '.networks["ai-nestor"].name | select(length > 0)') || exit 1; \
	(docker network inspect "$$network" >/dev/null 2>&1 || docker network create "$$network") || exit 1; \
	printf '✅ Ensured Nestor AI network %s exists.\n' "$$network"
.PHONY: nestor-ai-network-ensure

VEGITO_DOCKER_BUILDX_BAKE ?= docker buildx bake --progress=plain \
	-f $(NESTOR_DIR)/docker-bake.hcl

VEGITO_DOCKER_BUILDX_BAKE_IMAGES ?= \
	nestor

$(VEGITO_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image): vegito-docker-buildx-setup
	@$(VEGITO_DOCKER_BUILDX_BAKE) --print $(@:%-image=%) 2>&1 | tee $@.make-logs
	@$(VEGITO_DOCKER_BUILDX_BAKE) --load $(@:%-image=%) 2>&1 | tee -a $@.make-logs
.PHONY: $(VEGITO_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image)

$(VEGITO_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image-ci): vegito-docker-buildx-setup
	@$(VEGITO_DOCKER_BUILDX_BAKE) --print $(@:%-image-ci=%-ci)
	@$(VEGITO_DOCKER_BUILDX_BAKE) --push $(@:%-image-ci=%-ci)
.PHONY: $(VEGITO_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image-ci)
