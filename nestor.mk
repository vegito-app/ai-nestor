export NESTOR_DIR ?= $(CURDIR)

NESTOR_DOCKER_IMAGES_BASE ?= vegito-ai-nestor

NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME ?= $(VEGITO_DOCKER_PUBLIC_REPOSITORY)/$(NESTOR_DOCKER_IMAGES_BASE)

export NESTOR_IMAGE_VERSION ?= $(NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME):nestor-$(VERSION)
export NESTOR_IMAGE_LATEST ?= $(NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME):nestor-latest

nestor-container-up: nestor-container-rm nestor-ai-network-ensure
	@$(NESTOR_DIR)/docker-compose-up.sh
	@$(NESTOR_DOCKER_COMPOSE) logs nestor
	@echo
	@echo Started Androïd studio display: 
	@echo Run "'make $(@:%-up=%-logs)'" to retrieve more logs
.PHONY: nestor-container-up

NESTOR_NETWORK ?= ai-nestor

nestor-ai-network-ensure:
	@docker network inspect $(NESTOR_NETWORK) > /dev/null 2>&1 || docker network create $(NESTOR_NETWORK)
	@echo "✅ Ensured Nestor AI network exists."
.PHONY: nestor-ai-network-ensure

NESTOR_DOCKER_BUILDX_BAKE ?= docker buildx bake --progress=plain \
	-f $(NESTOR_DIR)/docker-bake.hcl

NESTOR_DOCKER_BUILDX_BAKE_IMAGES ?= \
	nestor

$(NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image): nestor-docker-buildx-setup
	@$(NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-image=%) 2>&1 | tee $@.make-logs
	@$(NESTOR_DOCKER_BUILDX_BAKE) --load $(@:%-image=%) 2>&1 | tee -a $@.make-logs
.PHONY: $(NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image)

$(NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image-ci): nestor-docker-buildx-setup
	@$(NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-image-ci=%-ci)
	@$(NESTOR_DOCKER_BUILDX_BAKE) --push $(@:%-image-ci=%-ci)
.PHONY: $(NESTOR_DOCKER_BUILDX_BAKE_IMAGES:%=vegito-%-image-ci)
