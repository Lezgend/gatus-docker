variable "REGISTRY" {
  default = "ghcr.io"
}

variable "IMAGE_NAME" {
  default = "lezgend/gatus"
}

variable "TAG" {
  default = "dev"
}

# Repo URL for the OCI source label. Kept separate from IMAGE_NAME because the
# image is named "gatus" while the repo hosting this Dockerfile may not be.
variable "SOURCE_URL" {
  default = "https://github.com/TwiN/gatus"
}

# Upstream ref to build. Keep this pinned for releases -- see the note in
# README.md about Docker caching the `git clone` layer.
variable "GATUS_REF" {
  default = "master"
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
    "org.opencontainers.image.description" = "Minimal scratch-based Gatus image"
    "org.opencontainers.image.source"      = SOURCE_URL
    "org.opencontainers.image.version"     = TAG
    "org.opencontainers.image.licenses"    = "Apache-2.0"
  }
}

# Multi-arch release target. On an amd64 runner the arm64 leg builds under
# QEMU, which is slow -- the Go compile and the UPX pack both run emulated.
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

  tags = [
    "${REGISTRY}/${IMAGE_NAME}:${TAG}",
    "${REGISTRY}/${IMAGE_NAME}:latest",
  ]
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
