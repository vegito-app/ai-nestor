GIT_HEAD_VERSION ?= $(shell git describe --tags --abbrev=7 --match "v*" 2>/dev/null)

export VERSION ?= $(GIT_HEAD_VERSION)

ifeq ($(strip $(VERSION)),)
export VERSION ?= latest
endif

VEGITO_PROJECT_NAME := vegito-nestor

COMPOSE_PROJECT_NAME ?= $(VEGITO_PROJECT_NAME)-$(VEGITO_PROJECT_USER)

VEGITO_DOCKER_PUBLIC_REGISTRY ?= registry-public.vegito.app

VEGITO_DOCKER_PUBLIC_REPOSITORY      := $(or $(VEGITO_DOCKER_PUBLIC_REPOSITORY), $(VEGITO_DOCKER_PUBLIC_REGISTRY)/vegito-app)
NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME := $(or $(LOCAL_DOCKER_PUBLIC_IMAGES_BASE_NAME), $(VEGITO_DOCKER_PUBLIC_REPOSITORY)/vegito-ai-nestor)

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

include lab.mk
include compose.mk
include docker.mk
include nestor.mk
include go.mk
include ollama.mk
include .devcontainer/devcontainer.mk

# Local/dev: build all images without pushing them.
# Tags are generated for all configured registries.
images: vegito-docker-images
.PHONY: images

# CI: build and push all images in parallel.
# Fastest path; requires runners with enough CPU, RAM and disk I/O.
images-ci: vegito-docker-images-multi-registry-release-ci
.PHONY: images-ci

images-pull: vegito-docker-compose-images-pull-parallel
.PHONY: images-pull

images-push: \
docker-login \
nestor-images-push
.PHONY: images-push

devcontainer: devcontainer-vscode
.PHONY: devcontainer

devcontainer-codespaces: devcontainer-vscode-codespaces
.PHONY: devcontainer-codespaces

docker-login: vegito-docker-login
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

docker-tags-md-ci: vegito-docker-buildx-tags-list-ci-md
.PHONY: docker-tags-md-ci

docker-login: vegito-docker-login
.PHONY: docker-login

docker-buildx-setup: vegito-docker-buildx-setup
.PHONY: docker-buildx-setup