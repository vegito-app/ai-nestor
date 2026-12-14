GOOGLE_CLOUD_DOCKER_REGISTRY ?= $(GOOGLE_CLOUD_REGION)-docker.pkg.devs
GOOGLE_CLOUD_PROJECT_DOCKER_REGISTRY ?= $(GOOGLE_CLOUD_DOCKER_REGISTRY)/$(GOOGLE_CLOUD_PROJECT_ID)

export VEGITO_DOCKER_VERSION ?= v0.0.52

export VEGITO_DOCKER_PUBLIC_REPOSITORY ?= docker.io/vegitoapp

ENABLE_LOCAL_CACHE ?= $(NESTOR_DOCKER_BUILD_ENABLE_LOCAL_CACHE)

nestor-docker-login-gcr: gcloud-auth-docker
	@echo "Logging into $(GOOGLE_CLOUD_PROJECT_DOCKER_REGISTRY)"
	@docker login $(GOOGLE_CLOUD_PROJECT_DOCKER_REGISTRY)
.PHONY: nestor-docker-login-gcr

nestor-docker-login-dockerhub:
	@echo "Logging into Docker Hub"
	@printf '%s' "$$VEGITO_DOCKERHUB_PAT" | docker login \
	  --username "$$VEGITO_DOCKERHUB_USERNAME" \
	  --password-stdin
.PHONY: nestor-docker-login-dockerhub

NESTOR_DOCKER_REGISTRIES ?= dockerhub # gcr 

nestor-docker-login: $(NESTOR_DOCKER_REGISTRIES:%=nestor-docker-login-%)
	@echo "🔐 Logged into: $(NESTOR_DOCKER_REGISTRIES)"
.PHONY: nestor-docker-login

nestor-docker-sock:
	@echo "🔨  Enabling docker.sock"
	@sudo chmod o+rw /var/run/docker.sock
.PHONY: nestor-docker-sock

nestor-docker-clean: 
	@echo "🧹 Cleaning up Docker..."
	@docker system prune --all --force
.PHONY: nestor-docker-clean

# Groups are used to manage the build process. 
# If an image is built in a group, all images in that group are built together.
NESTOR_DOCKER_BUILDX_BUILD_GROUPS ?= \
  applications

# Build all images (dev)
# In this variant, images are built and loaded into the local Docker daemon.
# The build does not push images to a remote registry.
nestor-docker-images: $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-images)
.PHONY: nestor-docker-images

$(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-images): nestor-docker-buildx-setup
	@$(NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-docker-images=vegito-nestor-%)
	@$(NESTOR_DOCKER_BUILDX_BAKE) --load $(@:%-docker-images=vegito-nestor-%)
.PHONY: $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-images)

nestor-docker-images-multi-registry-release: $(NESTOR_DOCKER_REGISTRIES:%=nestor-docker-images-%-release)
	@echo "✅ DevBuilt local images tagged for all registries successfully. No push performed."
.PHONY: nestor-docker-images-multi-registry-release

nestor-docker-images-dockerhub-release: nestor-docker-images-ci
.PHONY: $(NESTOR_DOCKER_REGISTRIES:%=nestor-docker-images-%-release)

nestor-docker-images-gcr-release: 
	@$(MAKE) nestor-docker-images-ci \
		NESTOR_PUBLIC_REPOSITORY=$(GOOGLE_CLOUD_PROJECT_DOCKER_REGISTRY)/docker-repository-public
.PHONY: $(NESTOR_DOCKER_REGISTRIES:%=nestor-docker-images-%-release)

# Build all images (CI)
# In this variant, images are built and pushed to the remote registry.
nestor-docker-images-ci: $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-images-ci)
.PHONY: nestor-docker-images-ci

$(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-images-ci): nestor-docker-buildx-setup
	@$(NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-docker-images-ci=vegito-nestor-%-ci)
	@$(NESTOR_DOCKER_BUILDX_BAKE) --push $(@:%-docker-images-ci=vegito-nestor-%-ci)
.PHONY: $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-images-ci)

nestor-docker-images-multi-registry-release-ci: $(NESTOR_DOCKER_REGISTRIES:%=nestor-docker-images-%-release-ci)
	@echo "✅ CI Built and pushed images to all registries successfully."
.PHONY: nestor-docker-images-multi-registry-release-ci


nestor-docker-group-tags-list-ci: $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-group-tags-list-ci)
.PHONY: nestor-docker-group-tags-list-ci

$(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-group-tags-list-ci):
	@$(NESTOR_DOCKER_BUILDX_BAKE) --print $(@:%-docker-group-tags-list-ci=vegito-nestor-%-ci) | jq -r '.target | to_entries[] | .value.tags[]'
.PHONY: $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS:%=%-docker-group-tags-list-ci)

nestor-docker-build-tags-list-ci-md:
	@echo "### 🐳 Docker Images Built (excluding latest):"
	@set -e; for group in $(NESTOR_DOCKER_BUILDX_BUILD_GROUPS); do \
	  echo "#### Group: '$$group'" ; \
	 $(MAKE) $$group-docker-group-tags-list-ci \
	 | grep -vE 'latest$$' \
	 | grep -v 'make\[1\]\:' \
	 | sed 's/^/- /' || echo "_no tags for group '$$group'_" ; \
	  echo "" ; \
	done
.PHONY: nestor-docker-build-tags-list-ci-md

NESTOR_DOCKER_BUILDX_NAME ?= vegito-project-builder
NESTOR_DOCKER_BUILDX_ARM_BUILDER_NAME ?= mac-arm

NESTOR_DOCKER_BUILDX_ARM_BUILDER_ENDPOINT ?= tcp://10.5.5.2:23751

# Ajout d'un context docker distant pour le Mac
nestor-docker-context-arm:
	@echo "🔨  Creating buildx context $(NESTOR_DOCKER_BUILDX_ARM_BUILDER_NAME)"
	@docker context inspect $(NESTOR_DOCKER_BUILDX_ARM_BUILDER_NAME) >/dev/null 2>&1 || \
	docker context create $(NESTOR_DOCKER_BUILDX_ARM_BUILDER_NAME) --docker "host=$(NESTOR_DOCKER_BUILDX_ARM_BUILDER_ENDPOINT)"
.PHONY: nestor-docker-context-arm

nestor-docker-context-arm-rm:
	@echo "🔨  Removing buildx context $(NESTOR_DOCKER_BUILDX_ARM_BUILDER_NAME)"
	@docker context rm $(NESTOR_DOCKER_BUILDX_ARM_BUILDER_NAME) || true
.PHONY: nestor-docker-context-arm-rm

nestor-docker-clean-all:
	@$(MAKE) -j \
	  nestor-docker-clean \
	  nestor-docker-buildx-clean \
	  nestor-docker-buildx-cache-clean
.PHONY: nestor-docker-clean-all

NESTOR_DOCKER_BUILDX_ENABLE_RAM_BUILDER ?= false

ifeq ($(NESTOR_DOCKER_BUILDX_ENABLE_RAM_BUILDER),true)
NESTOR_DOCKER_BUILDX_CREATE_DRIVER_OPTS += memory=20g
endif

NESTOR_DOCKER_BUILDX_ENABLE_MAC_BUILDER ?= false


# Ajout d'un context docker distant pour le Mac
vegito-docker-context-arm:
	@echo "🔨  Creating buildx context $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME)"
	@$(DOCKER) context inspect $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) >/dev/null 2>&1 || \
	  $(DOCKER) context create $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) --docker "host=$(VEGITO_DOCKER_BUILDX_ARM_BUILDER_ENDPOINT)"
.PHONY: vegito-docker-context-arm

vegito-docker-context-arm-rm:
	@echo "🔨  Removing buildx context $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME)"
	@$(DOCKER) context rm $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) || true
.PHONY: vegito-docker-context-arm-rm

vegito-docker-clean-all:
	@$(MAKE) -j \
	  vegito-docker-clean \
	  vegito-docker-buildx-clean \
	  vegito-docker-buildx-cache-clean
.PHONY: vegito-docker-clean-all
 
VEGITO_DOCKER_BUILDX_ARM_ENABLE_BUILDER ?= false

ifeq ($(VEGITO_DOCKER_BUILDX_ARM_ENABLE_BUILDER),true)
VEGITO_DOCKER_BUILDX_CREATE_DRIVER_OPTS += memory=20g
endif

VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG ?= $(LOCAL_DIR)/buildkitd-arm64.toml

vegito-docker-buildx-setup:
	@echo "🔨  Creating buildx context $(VEGITO_DOCKER_BUILDX_NAME)"
ifeq ($(VEGITO_DOCKER_BUILDX_ARM_ENABLE_BUILDER),true)
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) >/dev/null 2>&1 || { \
	  docker context use default && \
	  docker buildx create \
	    --name $(VEGITO_DOCKER_BUILDX_NAME) \
	    --driver docker-container \
	    --use \
	    --platform linux/amd64 \
	    $(VEGITO_DOCKER_BUILDX_CREATE_DRIVER_OPTS:%=--driver-opt "%"); \
	}
	@$(MAKE) vegito-docker-context-arm
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) | grep $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) >/dev/null 2>&1 || \
	  docker buildx create \
		--buildkitd-config $(VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG) \
	    --append \
	    --name $(VEGITO_DOCKER_BUILDX_NAME) \
	    --platform linux/arm64 \
	    $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME)
else
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) >/dev/null 2>&1 || { \
	  docker context use default && \
	  docker buildx create \
	    --name $(VEGITO_DOCKER_BUILDX_NAME) \
	    --driver docker-container \
		--driver-opt memory=8g \
		--buildkitd-config $(VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG) \
	    --use \
	    --platform linux/arm64 \
	    --platform linux/amd64 \
	    $(VEGITO_DOCKER_BUILDX_CREATE_DRIVER_OPTS:%=--driver-opt "%"); \
	}
	@docker run --privileged --rm tonistiigi/binfmt --install all
endif
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) --bootstrap
	@$(MAKE) vegito-docker-buildx-configure-dns
.PHONY: vegito-docker-buildx-setup

vegito-docker-buildx-rm:
	@echo "🔨  Removing buildx context $(VEGITO_DOCKER_BUILDX_NAME)"
	@-$(DOCKER) buildx rm $(VEGITO_DOCKER_BUILDX_NAME)
.PHONY: vegito-docker-buildx-rm

vegito-docker-buildx-clean:
	@echo "🧹 Cleaning up Docker Buildx cache..."
	@$(DOCKER) buildx prune --all --force
.PHONY: vegito-docker-buildx-clean

vegito-docker-buildx-cache-clean: 
	@echo "🧹 Cleaning up Docker Buildx cache..."
	@bash -c '\
	  for i in $$(find . -name "vegito-docker-buildx-cache" -type d) ; do \
	    echo $$i ; \
	    echo Removing $$(du -sh $$i) ; \
		rm -rf $$i ; \
	  done \
	'
.PHONY: vegito-docker-buildx-cache-clean

# Force the local Docker gateway DNS for the native BuildKit daemon.
# This avoids inheriting the LAN DHCP DNS, which cannot resolve Vegito registries.
VEGITO_DOCKER_BUILDX_NATIVE_DNS ?= 172.16.0.1

vegito-docker-buildx-configure-dns:
	@echo "🔧 Configuring native BuildKit DNS: $(VEGITO_DOCKER_BUILDX_NATIVE_DNS)"
	@docker --context default exec \
		buildx_buildkit_$(VEGITO_DOCKER_BUILDX_NAME)0 \
		sh -c 'printf "nameserver %s\n" "$(VEGITO_DOCKER_BUILDX_NATIVE_DNS)" > /etc/resolv.conf'
.PHONY: vegito-docker-buildx-configure-dns

# Ajout d'un context docker distant pour le Mac
vegito-docker-context-arm:
	@echo "🔨  Creating buildx context $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME)"
	@$(DOCKER) context inspect $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) >/dev/null 2>&1 || \
	  $(DOCKER) context create $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) --docker "host=$(VEGITO_DOCKER_BUILDX_ARM_BUILDER_ENDPOINT)"
.PHONY: vegito-docker-context-arm

vegito-docker-context-arm-rm:
	@echo "🔨  Removing buildx context $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME)"
	@$(DOCKER) context rm $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) || true
.PHONY: vegito-docker-context-arm-rm

vegito-docker-clean-all:
	@$(MAKE) -j \
	  vegito-docker-clean \
	  vegito-docker-buildx-clean \
	  vegito-docker-buildx-cache-clean
.PHONY: vegito-docker-clean-all
 
VEGITO_DOCKER_BUILDX_ARM_ENABLE_BUILDER ?= false

ifeq ($(VEGITO_DOCKER_BUILDX_ARM_ENABLE_BUILDER),true)
VEGITO_DOCKER_BUILDX_CREATE_DRIVER_OPTS += memory=20g
endif

VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG ?= $(LOCAL_DIR)/buildkitd-arm64.toml

vegito-docker-buildx-setup:
	@echo "🔨  Creating buildx context $(VEGITO_DOCKER_BUILDX_NAME)"
ifeq ($(VEGITO_DOCKER_BUILDX_ARM_ENABLE_BUILDER),true)
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) >/dev/null 2>&1 || { \
	  docker context use default && \
	  docker buildx create \
	    --name $(VEGITO_DOCKER_BUILDX_NAME) \
	    --driver docker-container \
	    --use \
	    --platform linux/amd64 \
	    $(VEGITO_DOCKER_BUILDX_CREATE_DRIVER_OPTS:%=--driver-opt "%"); \
	}
	@$(MAKE) vegito-docker-context-arm
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) | grep $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME) >/dev/null 2>&1 || \
	  docker buildx create \
		--buildkitd-config $(VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG) \
	    --append \
	    --name $(VEGITO_DOCKER_BUILDX_NAME) \
	    --platform linux/arm64 \
	    $(VEGITO_DOCKER_BUILDX_ARM_BUILDER_NAME)
else
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) >/dev/null 2>&1 || { \
	  docker context use default && \
	  docker buildx create \
	    --name $(VEGITO_DOCKER_BUILDX_NAME) \
	    --driver docker-container \
		--driver-opt memory=8g \
		--buildkitd-config $(VEGITO_DOCKER_BUILDKITD_ARM64_CONFIG) \
	    --use \
	    --platform linux/arm64 \
	    --platform linux/amd64 \
	    $(VEGITO_DOCKER_BUILDX_CREATE_DRIVER_OPTS:%=--driver-opt "%"); \
	}
	@docker run --privileged --rm tonistiigi/binfmt --install all
endif
	@docker buildx inspect $(VEGITO_DOCKER_BUILDX_NAME) --bootstrap
	@$(MAKE) vegito-docker-buildx-configure-dns
.PHONY: vegito-docker-buildx-setup

vegito-docker-buildx-rm:
	@echo "🔨  Removing buildx context $(VEGITO_DOCKER_BUILDX_NAME)"
	@-$(DOCKER) buildx rm $(VEGITO_DOCKER_BUILDX_NAME)
.PHONY: vegito-docker-buildx-rm

vegito-docker-buildx-clean:
	@echo "🧹 Cleaning up Docker Buildx cache..."
	@$(DOCKER) buildx prune --all --force
.PHONY: vegito-docker-buildx-clean

vegito-docker-buildx-cache-clean: 
	@echo "🧹 Cleaning up Docker Buildx cache..."
	@bash -c '\
	  for i in $$(find . -name "vegito-docker-buildx-cache" -type d) ; do \
	    echo $$i ; \
	    echo Removing $$(du -sh $$i) ; \
		rm -rf $$i ; \
	  done \
	'
.PHONY: vegito-docker-buildx-cache-clean

# Force the local Docker gateway DNS for the native BuildKit daemon.
# This avoids inheriting the LAN DHCP DNS, which cannot resolve Vegito registries.
VEGITO_DOCKER_BUILDX_NATIVE_DNS ?= 172.16.0.1

vegito-docker-buildx-configure-dns:
	@echo "🔧 Configuring native BuildKit DNS: $(VEGITO_DOCKER_BUILDX_NATIVE_DNS)"
	@docker --context default exec \
		buildx_buildkit_$(VEGITO_DOCKER_BUILDX_NAME)0 \
		sh -c 'printf "nameserver %s\n" "$(VEGITO_DOCKER_BUILDX_NATIVE_DNS)" > /etc/resolv.conf'
.PHONY: vegito-docker-buildx-configure-dns
