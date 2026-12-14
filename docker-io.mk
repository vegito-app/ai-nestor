export VEGITO_DOCKER_HUB_REGISTRY ?= docker.io/vegitoapp

DOCKERHUB_USERNAME ?= $(VEGITO_DOCKERHUB_USERNAME)
DOCKERHUB_PAT ?= $(VEGITO_DOCKERHUB_PAT)

vegito-dockerhub-docker-login:
	@echo "Logging into Docker Hub"
	@printf '%s' "$$VEGITO_DOCKERHUB_PAT" | docker login \
	  --username "$$VEGITO_DOCKERHUB_USERNAME" \
	  --password-stdin
.PHONY: vegito-dockerhub-docker-login

vegito-docker-hub-images-release: vegito-docker-buildx-images-release
.PHONY: vegito-docker-hub-images-release

vegito-docker-hub-images-release-ci: vegito-docker-buildx-images-release
.PHONY: vegito-docker-hub-images-release-ci
