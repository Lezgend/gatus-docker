variable "REGISTRY" {
  default = "ghcr.io"
}

variable "IMAGE_NAME" {
  default = "lezgend/gatus"
}

variable "TAG" {
  default = "dev"
}

variable "SOURCE_URL" {
  default = "https://github.com/TwiN/gatus"
}

# Upstream ref to build. Keep this pinned for releases -- see the note in
# README.md about Docker caching the `git clone` layer.
variable "GATUS_REF" {
  default = "master"
}

# Upstream release tag (e.g. v5.38.0), set by CI for real releases only. When
# set, the image also gets an `upstream-<tag>` tag, which CI uses to tell whether
# that upstream version was already shipped.
variable "UPSTREAM_TAG" {
  default = ""
}

group "default" {
  targets = ["multiarch"]
}

target "_common" {
  context    = "."
  dockerfile = "Dockerfile"

  args = {
    GATUS_REF = GATUS_REF
  }

  labels = {
    "org.opencontainers.image.title"       = "gatus"
    "org.opencontainers.image.description" = "Minimal scratch-based Gatus ${GATUS_REF} image"
    "org.opencontainers.image.source"      = SOURCE_URL
    "org.opencontainers.image.version"     = TAG
    "org.opencontainers.image.licenses"    = "Apache-2.0"
  }
}

# Multi-arch release target. The Dockerfile's builder stage runs on the native
# runner and cross-compiles, and the final scratch stage is only COPY, so no leg
# runs under QEMU emulation.
target "multiarch" {
  inherits  = ["_common"]
  platforms = [
    "linux/amd64",
    "linux/arm64",
    "linux/arm/v7",
    "linux/arm/v6",
    "linux/386",
    "linux/s390x",
    "linux/ppc64le",
    "linux/riscv64",
  ]

  tags = concat(
    [
      "${REGISTRY}/${IMAGE_NAME}:${TAG}",
      "${REGISTRY}/${IMAGE_NAME}:latest",
    ],
    UPSTREAM_TAG != "" ? ["${REGISTRY}/${IMAGE_NAME}:upstream-${UPSTREAM_TAG}"] : [],
  )
}

# Single-arch target for fast iteration: `docker buildx bake amd64`
target "amd64" {
  inherits  = ["_common"]
  platforms = ["linux/amd64"]

  tags = ["${REGISTRY}/${IMAGE_NAME}:${TAG}-amd64"]
}

# Native-arch build, no platform pinning: `docker buildx bake native --load`
target "native" {
  inherits = ["_common"]
  tags     = ["${REGISTRY}/${IMAGE_NAME}:${TAG}-native"]
}
