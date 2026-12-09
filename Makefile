VEGITO_PROJECT_NAME := vegito-nestor
GIT_HEAD_VERSION ?= $(shell git describe --tags --abbrev=7 --match "v*" 2>/dev/null)

COMPOSE_PROJECT_NAME ?= $(VEGITO_PROJECT_NAME)-$(VEGITO_PROJECT_USER)
# LOCAL_DOCKER_BUILDX_CI_BUILD_GROUPS := # applications
ifdef VERSION
LOCAL_VERSION := $(VERSION)
endif

LOCAL_VERSION ?= $(GIT_HEAD_VERSION)

ifeq ($(LOCAL_VERSION),)
LOCAL_VERSION := latest
endif

VERSION ?= $(LOCAL_VERSION)

export NESTOR_PUBLIC_REPOSITORY ?= $(VEGITO_DOCKER_PUBLIC_REPOSITORY)

export VEGITO_DOCKER_PUBLIC_IMAGE ?= $(VEGITO_DOCKER_PUBLIC_REPOSITORY)/vegito-docker
export VEGITO_DOCKER_NESTOR_DEBIAN_CONTEXT ?= "docker-image://$(VEGITO_DOCKER_PUBLIC_IMAGE):trixie-debian-project-golang-ai-dockerd-v0.0.38"

include compose.mk
include docker.mk
include nestor.mk
include go.mk
include ollama.mk
include .devcontainer/devcontainer.mk

# Local/dev: build all images without pushing them.
# Tags are generated for all configured registries.
images: nestor-docker-images
.PHONY: images

# CI: build and push all images in parallel.
# Fastest path; requires runners with enough CPU, RAM and disk I/O.
images-ci:  \
docker-login \
nestor-docker-images-multi-registry-release
.PHONY: images-ci

images-pull: \
nestor-docker-compose-images-pull-parallel
.PHONY: images-pull

images-push: \
docker-login \
nestor-images-push
.PHONY: images-push

devcontainer: devcontainer-vscode
.PHONY: devcontainer

devcontainer-codespaces: devcontainer-vscode-codespaces
.PHONY: devcontainer-codespaces

docker-login: nestor-docker-login-dockerhub
.PHONY: docker-login

llmfit-recommend: nestor-llmfit-recommend
.PHONY: llmfit-recommend

server-restart:
	@$(MAKE) nestor-container-rm
	@$(MAKE) nestor-container-up
.PHONY: server-rebuild

server-rebuild: images
	@$(MAKE) nestor-container-rm
	@$(MAKE) nestor-container-up
.PHONY: server-rebuild