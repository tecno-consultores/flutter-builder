variable "BASE_IMAGE_NAME" {
  default = "sinfallas/base-flutter"
}

variable "DEBUG_IMAGE_NAME" {
  default = "sinfallas/flutter-debug"
}

variable "DEBUG_BASE_IMAGE" {
  default = "sinfallas/base-flutter:3.50"
}

variable "BUILDER_IMAGE_NAME" {
  default = "sinfallas/flutter-builder"
}

variable "FLUTTER_MINOR" {
  default = "3.50"
}

variable "BUILD_DATE" {
  default = ""
}

variable "HOST_PLATFORM" {
  default = "linux/amd64"
}

variable "PLATFORMS" {
  default = "linux/arm64,linux/amd64"
}

group "default" {
  targets = ["validate-base"]
}

target "_base_common" {
  context    = "."
  dockerfile = "Dockerfile-base"
  pull       = true
  args = {
    BUILD_DATE = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
}

target "validate-base" {
  inherits  = ["_base_common"]
  platforms = [HOST_PLATFORM]
  tags      = ["${BASE_IMAGE_NAME}:validate-${FLUTTER_MINOR}"]
  output    = ["type=docker,compression=uncompressed"]
}

target "validate-base-arm64" {
  inherits  = ["_base_common"]
  platforms = ["linux/arm64"]
  tags      = ["${BASE_IMAGE_NAME}:validate-arm64-${FLUTTER_MINOR}"]
  output    = ["type=docker,compression=uncompressed"]
}

target "release-base" {
  inherits  = ["_base_common"]
  platforms = split(",", PLATFORMS)
  tags = [
    "${BASE_IMAGE_NAME}:${FLUTTER_MINOR}",
    "${BASE_IMAGE_NAME}:stable",
    "${BASE_IMAGE_NAME}:latest",
  ]
}

target "_debug_common" {
  context    = "."
  dockerfile = "Dockerfile-debug"
  pull       = true
  platforms  = ["linux/amd64"]
  args = {
    BASE_IMAGE = DEBUG_BASE_IMAGE
    BUILD_DATE = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
}

target "validate-debug" {
  inherits = ["_debug_common"]
  tags     = ["${DEBUG_IMAGE_NAME}:validate-${FLUTTER_MINOR}"]
  output   = ["type=docker,compression=uncompressed"]
}

target "release-debug" {
  inherits = ["_debug_common"]
  tags = [
    "${DEBUG_IMAGE_NAME}:${FLUTTER_MINOR}",
    "${DEBUG_IMAGE_NAME}:stable",
    "${DEBUG_IMAGE_NAME}:latest",
  ]
}

target "release-builder" {
  context    = "."
  dockerfile = "Dockerfile"
  pull       = true
  platforms  = ["linux/amd64"]
  args = {
    BUILD_DATE = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
  tags = ["${BUILDER_IMAGE_NAME}:latest"]
}
