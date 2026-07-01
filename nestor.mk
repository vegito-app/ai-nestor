export VEGITO_AI_NESTOR_DIR ?= $(CURDIR)
export VEGITO_AI_NESTOR_IMAGES_BASE_NAME ?= docker.io/dbndev/vegito-ai-nestor
export VEGITO_AI_NESTOR_IMAGE_VERSION ?= $(VEGITO_AI_NESTOR_IMAGES_BASE_NAME):nestor-$(VERSION)
export VEGITO_AI_NESTOR_IMAGE_LATEST ?= $(VEGITO_AI_NESTOR_IMAGES_BASE_NAME):nestor-latest

vegito-ai-nestor-container-up: vegito-ai-nestor-container-rm vegito-ai-nestor-ai-network-ensure
	@$(VEGITO_AI_NESTOR_DIR)/docker-compose-up.sh
	@$(VEGITO_AI_NESTOR_DOCKER_COMPOSE) logs nestor
	@echo
	@echo Started Androïd studio display: 
	@echo Run "'make $(@:%-up=%-logs)'" to retrieve more logs
.PHONY: vegito-ai-nestor-container-up

VEGITO_AI_NESTOR_NETWORK ?= ai-nestor

vegito-ai-nestor-ai-network-ensure:
	@docker network inspect $(VEGITO_AI_NESTOR_NETWORK) > /dev/null 2>&1 || docker network create $(VEGITO_AI_NESTOR_NETWORK)
	@echo "✅ Ensured Nestor AI network exists."
.PHONY: vegito-ai-nestor-ai-network-ensure

VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE ?= docker buildx bake --progress=plain \
	-f $(VEGITO_AI_NESTOR_DIR)/docker-bake.hcl

VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE_IMAGES ?= \
	nestor

$(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image): vegito-docker-buildx-setup
	@$(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-image=%) 2>&1 | tee $@.make-logs
	@$(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE) --load $(@:%-image=%) 2>&1 | tee -a $@.make-logs
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image)

$(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image-ci): vegito-docker-buildx-setup
	@$(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-image-ci=%-ci)
	@$(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE) --push $(@:%-image-ci=%-ci)
.PHONY: $(VEGITO_AI_NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image-ci)
