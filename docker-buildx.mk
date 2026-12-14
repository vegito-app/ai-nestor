export VEGITO_DOCKER_BUILDX_NAME ?= vegito-project-builder

export VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME ?= \
	$(VEGITO_DOCKER_BUILDX_NAME)-arm

export VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG ?= \
	$(CURDIR)/buildkitd-arm64.toml

export VEGITO_DOCKER_BUILDX_ARM_BUILDER_ENDPOINT ?= tcp://arm-builder:2375

# Docker contexts

vegito-docker-buildx-context-arm:
	@docker-context-arm
.PHONY: vegito-docker-buildx-context-arm

vegito-docker-buildx-context-arm-rm:
	@docker-context-arm-rm
.PHONY: vegito-docker-buildx-context-arm-rm

# Buildx lifecycle

vegito-docker-buildx-setup:
	@docker-buildx-setup
.PHONY: vegito-docker-buildx-setup

vegito-docker-buildx-status:
	@docker-buildx-status
.PHONY: vegito-docker-buildx-status

vegito-docker-buildx-rm:
	@docker-buildx-rm
.PHONY: vegito-docker-buildx-rm

vegito-docker-buildx-restart:
	@docker-buildx-restart
.PHONY: vegito-docker-buildx-restart

# Force the local Docker gateway DNS for the native BuildKit daemon.
# This avoids inheriting the LAN DHCP DNS, which cannot resolve Vegito registries.
export VEGITO_DOCKER_BUILDX_NATIVE_DNS ?= 172.16.0.1

vegito-docker-buildx-configure-dns:
	@docker-buildx-configure-dns
.PHONY: vegito-docker-buildx-configure-dns

vegito-docker-binfmt-setup:
	@docker-binfmt-setup
.PHONY: vegito-docker-binfmt-setup

# Buildx cache management

vegito-docker-buildx-clean:
	@docker-buildx-clean --all --force
.PHONY: vegito-docker-buildx-clean

vegito-docker-buildx-cache-status:
	@docker-buildx-cache-status
.PHONY: vegito-docker-buildx-cache-status

vegito-docker-buildx-cache-clean:
	@docker-buildx-cache-clean --force
.PHONY: vegito-docker-buildx-cache-clean

# This is used to build a specific group of Docker Bake targets.
# The value can be set to any of the groups named with '*-release' suffix, defined in the docker-bake.hcl file.
# For example, if you have a group called "vegito-app-release", you can set this variable to "vegito-app".
LOCAL_DOCKER_BUILDX_RELEASE_IMAGES_GROUPS ?= vegito-app

vegito-docker-buildx-groups-images-release: $(LOCAL_DOCKER_BUILDX_RELEASE_IMAGES_GROUPS:%=vegito-docker-buildx-%-images-release)
.PHONY: vegito-docker-buildx-groups-images-release

$(LOCAL_DOCKER_BUILDX_RELEASE_IMAGES_GROUPS:%=vegito-docker-buildx-%-images-release):
	@$(LOCAL_DOCKER_BUILDX_BAKE) --print $(@:vegito-docker-buildx-%-images=%)
	@$(LOCAL_DOCKER_BUILDX_BAKE) --load $(@:vegito-docker-buildx-%-images=%)
.PHONY: $(LOCAL_DOCKER_BUILDX_RELEASE_IMAGES_GROUPS:%=vegito-docker-buildx-%-images-release)

vegito-docker-buildx-images-multi-registry-release-ci: $(VEGITO_DOCKER_REGISTRIES:%=vegito-docker-buildx-%-images-release-ci)
.PHONY: vegito-docker-buildx-images-multi-registry-release-ci

$(VEGITO_DOCKER_REGISTRIES:%=vegito-docker-buildx-%-images-release-ci):
	@$(LOCAL_DOCKER_BUILDX_BAKE) --print $(@:vegito-docker-buildx-%-images-ci=%-ci)
	@$(LOCAL_DOCKER_BUILDX_BAKE) --push $(@:vegito-docker-buildx-%-images-ci=%-ci)
.PHONY: $(VEGITO_DOCKER_REGISTRIES:%=vegito-docker-buildx-%-images-release-ci)

VEGITO_DOCKER_BUILDX_BAKE_TARGETS_BUILD_GROUPS ?= \
vegito-release # \
# 	release \
# 	local-project-builder \
# 	local-firebase-emulators \
# 	local-github-actions-runner \
# 	local-robotframework \
# 	local-stripe \
# 	local-trivy \
# 	local-vault-dev \
# 	vegito-example-application \
# 	vegito-example-application-builders \
# 	vegito-example-application-services \
# 	vegito-example-application-applications \
# 	vegito-example-application-release \
# 	vegito-example-application-builder \
# 	vegito-example-application-backend \
# 	vegito-example-application-mobile \
# 	vegito-example-application-tests 

vegito-docker-buildx-group-tags-list-ci: $(VEGITO_DOCKER_BUILDX_BAKE_TARGETS_BUILD_GROUPS:%=%-docker-buildx-group-tags-list-ci)
.PHONY: vegito-docker-buildx-group-tags-list-ci

$(VEGITO_DOCKER_BUILDX_BAKE_TARGETS_BUILD_GROUPS:%=%-docker-buildx-group-tags-list-ci):
	$(VEGITO_DOCKER_BUILDX_BAKE) --print $(@:%-docker-buildx-group-tags-list-ci=%-ci) | jq -r '.target | to_entries[] | .value.tags[]'
.PHONY: $(VEGITO_DOCKER_BUILDX_BAKE_TARGETS_BUILD_GROUPS:%=%-docker-buildx-group-tags-list-ci)

vegito-docker-buildx-tags-list-ci-md:
	@echo "### 🐳 Docker Release Image Tags (excluding latest):"
	@set -e; \
	for group in $(VEGITO_DOCKER_BUILDX_BAKE_TARGETS_BUILD_GROUPS); do \
	  echo "#### Group: '$$group'"; \
	  json="$$( $(VEGITO_DOCKER_BUILDX_BAKE) --print "$$group-ci" )" || exit 1; \
	  printf '%s\n' "$$json" | jq -r '[.target[] | .tags[]? | select(endswith("latest") | not)] | unique | if length == 0 then "_no versioned tags_" else .[] | "- " + . end'; \
	  echo ""; \
	done
.PHONY: vegito-docker-buildx-tags-list-ci-md

DOCKER ?= docker

$(VEGITO_DOCKER_BUILDX_BAKE_TARGETS:%=vegito-docker-buildx-%-images-update-local):
	@$(VEGITO_DOCKER_BUILDX_BAKE) --print $(@:vegito-docker-buildx-%-images-update-local=vegito-%)
	@$(VEGITO_DOCKER_BUILDX_BAKE) --load $(@:vegito-docker-buildx-%-images-update-local=vegito-%)
.PHONY: $(VEGITO_DOCKER_BUILDX_BAKE_TARGETS:%=vegito-docker-buildx-%-images-update-local)

$(VEGITO_DOCKER_BUILDX_BAKE_TARGETS:%=vegito-docker-buildx-%-images-update):
	@$(VEGITO_DOCKER_BUILDX_BAKE) --print $(@:vegito-docker-buildx-%-images-update=vegito-%-ci)
	@$(VEGITO_DOCKER_BUILDX_BAKE) --push $(@:vegito-docker-buildx-%-images-update=vegito-%-ci)
.PHONY: $(VEGITO_DOCKER_BUILDX_BAKE_TARGETS:%=vegito-docker-buildx-%-images-update)

VEGITO_DOCKER_IMAGES_RELEASE_TARGET ?= vegito-release

vegito-docker-buildx-images-release:
	@$(VEGITO_DOCKER_BUILDX_BAKE) --print $(VEGITO_DOCKER_IMAGES_RELEASE_TARGET)
	@$(VEGITO_DOCKER_BUILDX_BAKE) --load $(VEGITO_DOCKER_IMAGES_RELEASE_TARGET)
.PHONY: vegito-docker-buildx-images-release

vegito-docker-buildx-images-release-ci:
	@$(VEGITO_DOCKER_BUILDX_BAKE) --print $(VEGITO_DOCKER_IMAGES_RELEASE_TARGET)-ci
	@$(VEGITO_DOCKER_BUILDX_BAKE) --push $(VEGITO_DOCKER_IMAGES_RELEASE_TARGET)-ci
.PHONY: vegito-docker-buildx-images-release-ci
