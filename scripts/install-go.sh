#!/usr/bin/env bash

set -xeuo pipefail

# Go 1.26 is the last release that runs on macOS 12 Monterey.
# https://go.dev/doc/go1.26#darwin
GO_VERSION="1.26.11"

case "$(uname -m)" in
  arm64) GO_ARCH="arm64" ;;
  x86_64) GO_ARCH="amd64" ;;
  *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

GO_PKG="go${GO_VERSION}.darwin-${GO_ARCH}.pkg"

curl -fL -o "$HOME/Downloads/${GO_PKG}" "https://go.dev/dl/${GO_PKG}"
