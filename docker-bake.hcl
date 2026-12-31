variable "NESTOR_PUBLIC_REPOSITORY" {
  default = "vegito-docker-repository-public"
}

variable "NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME" {
  default = "${NESTOR_PUBLIC_REPOSITORY}/vegito-ai-nestor"
}

# variable "NESTOR_PRIVATE_IMAGES_BASE_NAME" {
#   default = "${NESTOR_PUBLIC_REPOSITORY}/vegito-nestor"
# }

variable "NESTOR_DIR" {
  default = "."
}

variable "VEGITO_DOCKER_BUILDX_LOCAL_CACHE_DIR" {
  default = "${NESTOR_DIR}/.containers/buildx-cache"
}

variable "NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_VERSION" {
  default = "${VEGITO_DOCKER_BUILDX_LOCAL_CACHE_DIR}/nestor-version"
}

variable "NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST" {
  default = "${VEGITO_DOCKER_BUILDX_LOCAL_CACHE_DIR}/nestor-latest"
}

variable "VERSION" {
  description = "current git tag or commit version"
  default     = "dev"
}

variable "platforms" {
  default = [
    "linux/amd64",
    "linux/arm64",
  ]
}

variable "USE_REGISTRY_CACHE" {
  default = false
  type    = bool
}

variable "ENABLE_LOCAL_CACHE" {
  default = false
  type    = bool
}

variable "NESTOR_CACHE_REPOSITORY" {
  default = "vegito-docker-repository-cache"
}

variable "NESTOR_IMAGE_DOCKER_BUILDX_CACHE_WRITE_VERSION" {
  description = "local write cache for vegito-nestor version image build"
  default     = "type=local,mode=max,dest=${NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_VERSION}"
}

variable "NESTOR_IMAGE_DOCKER_BUILDX_CACHE_WRITE_LATEST" {
  description = "local write cache for vegito-nestor latest image build"
  default     = "type=local,mode=max,dest=${NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST}"
}

variable "NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_READ_VERSION" {
  description = "local read cache for vegito-nestor version image build (cannot be used before first write)"
  default     = "type=local,src=${NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_VERSION}"
}

variable "NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_READ_LATEST" {
  description = "local read cache for vegito-nestor latest image build (cannot be used before first write)"
  default     = "type=local,src=${NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST}"
}

variable "NESTOR_CACHE_IMAGES_BASE" {
  default = "${NESTOR_CACHE_REPOSITORY}/vegito-nestor"
}

variable "NESTOR_IMAGE_REGISTRY_CACHE" {
  default = "${NESTOR_CACHE_IMAGES_BASE}/nestor"
}

variable "NESTOR_IMAGE_LATEST" {
  default = "${NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME}:nestor-latest"
}

variable "NESTOR_IMAGE_VERSION" {
  default = "${NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME}:nestor-${VERSION}"
}

variable "VEGITO_DOCKER_VERSION" {
  default = "latest"
}

variable "VEGITO_DOCKER_NESTOR_DEBIAN_CONTEXT" {
  default = "docker-image://${NESTOR_PUBLIC_REPOSITORY}/vegito-docker:trixie-debian-project-obs-vscode-desktop-x-golang-ai-dockerd-${VEGITO_DOCKER_VERSION}"
}

variable "VEGITO_DOCKER_NESTOR_GOLANG_CONTEXT" {
  default = "docker-image://${NESTOR_PUBLIC_REPOSITORY}/vegito-docker:trixie-debian-golang-${VEGITO_DOCKER_VERSION}"
}

group "vegito-release" {
  targets = [
    "vegito-nestor",
    "vegito-nestor-lite",
    "vegito-nestor-desktop",
  ]
}

group "vegito-release-ci" {
  targets = [
    "vegito-nestor-ci",
    "vegito-nestor-lite-ci",
  ]
}

variable "NESTOR_GITHUB_NETRC" {
  default = null
}

target "nestor-build-auth" {
  secret = NESTOR_GITHUB_NETRC != null ? [{ id = "github_netrc", src = NESTOR_GITHUB_NETRC }] : []
}

target "vegito-nestor-base" {
  inherits = ["nestor-build-auth"]
  context = NESTOR_DIR
  args = {
    debian_version = "trixie"
  }
  contexts = {
    debian = VEGITO_DOCKER_NESTOR_DEBIAN_CONTEXT
    golang = VEGITO_DOCKER_NESTOR_GOLANG_CONTEXT
  }
}

target "vegito-nestor-version-ci" {
  inherits = ["vegito-nestor-base"]
  tags = [
    NESTOR_IMAGE_VERSION,
  ]
  cache-from = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_IMAGE_REGISTRY_CACHE}",
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_READ_VERSION
    ] : [],
    [
      NESTOR_IMAGE_LATEST
    ]
  )
  cache-to = concat(
    ENABLE_LOCAL_CACHE ? [
      NESTOR_IMAGE_DOCKER_BUILDX_CACHE_WRITE_VERSION
    ] : []
  )
  platforms = platforms
}

group "vegito-nestor-ci" {
  targets = [
    "vegito-nestor-version-ci",
    "vegito-nestor-latest-ci",
  ]
}

target "vegito-nestor-latest-ci" {
  inherits = ["vegito-nestor-base"]
  tags = [
    NESTOR_IMAGE_LATEST,
  ]
  cache-from = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_IMAGE_REGISTRY_CACHE}"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_READ_LATEST
    ] : [],
    [
      NESTOR_IMAGE_LATEST
    ]
  )
  cache-to = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_IMAGE_REGISTRY_CACHE},mode=max"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      NESTOR_IMAGE_DOCKER_BUILDX_CACHE_WRITE_LATEST
    ] : [],
    [
      "type=inline"
    ]
  )
  platforms = platforms
}

target "vegito-nestor" {
  inherits = ["vegito-nestor-base"]
  tags = [
    NESTOR_IMAGE_LATEST,
    NESTOR_IMAGE_VERSION,
  ]
  cache-from = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_IMAGE_REGISTRY_CACHE}"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      NESTOR_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_READ_LATEST
    ] : [],
    [
      NESTOR_IMAGE_LATEST,
      NESTOR_IMAGE_LATEST
    ]
  )
  cache-to = concat(
    ENABLE_LOCAL_CACHE ? [
      NESTOR_IMAGE_DOCKER_BUILDX_CACHE_WRITE_LATEST
    ] : []
  )
}

variable "NESTOR_LITE_IMAGE_LATEST" {
  default = "${NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME}:nestor-lite-latest"
}

variable "NESTOR_LITE_IMAGE_VERSION" {
  default = "${NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME}:nestor-lite-${VERSION}"
}

variable "NESTOR_LITE_IMAGE_REGISTRY_CACHE" {
  default = "${NESTOR_CACHE_IMAGES_BASE}/nestor-lite"
}

variable "NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_VERSION" {
  default = "${VEGITO_DOCKER_BUILDX_LOCAL_CACHE_DIR}/nestor-lite-version"
}

variable "NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST" {
  default = "${VEGITO_DOCKER_BUILDX_LOCAL_CACHE_DIR}/nestor-lite-latest"
}

variable "VEGITO_DOCKER_NESTOR_LITE_DEBIAN_CONTEXT" {
  default = "docker-image://${NESTOR_PUBLIC_REPOSITORY}/vegito-docker:trixie-debian-project-golang-ai-dockerd-latest"
}

target "vegito-nestor-lite-base" {
  inherits = ["nestor-build-auth"]
  contexts = {
    debian = VEGITO_DOCKER_NESTOR_LITE_DEBIAN_CONTEXT
    golang = VEGITO_DOCKER_NESTOR_GOLANG_CONTEXT
  }
}

target "vegito-nestor-lite" {
  inherits = ["vegito-nestor-lite-base"]

  tags = [
    NESTOR_LITE_IMAGE_LATEST,
    NESTOR_LITE_IMAGE_VERSION,
  ]

  cache-from = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_LITE_IMAGE_REGISTRY_CACHE}"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      "type=local,src=${NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST}"
    ] : [],
    [
      NESTOR_LITE_IMAGE_LATEST
    ]
  )

  cache-to = concat(
    ENABLE_LOCAL_CACHE ? [
      "type=local,mode=max,dest=${NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST}"
    ] : []
  )
}


group "vegito-nestor-lite-ci" {
  description = "Build and push Nestor images"
  targets = [
    "vegito-nestor-lite-version-ci",
    "vegito-nestor-lite-latest-ci",
  ]
}

target "vegito-nestor-lite-version-ci" {
  inherits = ["vegito-nestor-lite-base"]

  tags = [
    NESTOR_LITE_IMAGE_VERSION,
  ]

  cache-from = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_LITE_IMAGE_REGISTRY_CACHE}"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      "type=local,src=${NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_VERSION}"
    ] : [],
    [
      NESTOR_LITE_IMAGE_LATEST
    ]
  )

  cache-to = concat(
    ENABLE_LOCAL_CACHE ? [
      "type=local,mode=max,dest=${NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_VERSION}"
    ] : []
  )

  platforms = platforms
}

target "vegito-nestor-lite-latest-ci" {
  inherits = ["vegito-nestor-lite-base"]

  tags = [
    NESTOR_LITE_IMAGE_LATEST,
  ]

  cache-from = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_LITE_IMAGE_REGISTRY_CACHE}"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      "type=local,src=${NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST}"
    ] : [],
    [
      NESTOR_LITE_IMAGE_LATEST
    ]
  )

  cache-to = concat(
    USE_REGISTRY_CACHE ? [
      "type=registry,ref=${NESTOR_LITE_IMAGE_REGISTRY_CACHE},mode=max"
    ] : [],
    ENABLE_LOCAL_CACHE ? [
      "type=local,mode=max,dest=${NESTOR_LITE_IMAGE_DOCKER_BUILDX_LOCAL_CACHE_LATEST}"
    ] : [],
    [
      "type=inline"
    ]
  )

  platforms = platforms
}

# Private amd64 workstation. Keep out of the public release groups.
target "vegito-nestor-desktop" {
  inherits = ["vegito-nestor-base"]
  target = "nestor-desktop"
  platforms = ["linux/amd64"]
  contexts = {
    desktop-debs = "${NESTOR_DIR}/.containers/nestor/desktop/packages"
  }
  tags = ["ai-nestor-local:desktop"]
}
