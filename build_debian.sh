#!/bin/bash
# Build the scc binary packages (.deb), one per architecture for every suite,
# from upstream's release tarballs.
#
# Upstream's Linux builds are static Go binaries (no libc dependency), so one
# package per architecture installs and runs on every suite.
#
# Upstream ships no man page and no completion files; the completions are
# generated with `scc completion <shell>`, run from the build host's own
# architecture build (the target binary may not run here, e.g. arm64).
#
# Produces: scc_<ver>-<build>~gaofn_<arch>.deb
#
# Usage: ./build_debian.sh <scc_version> <build_version> [amd64|arm64|i386|all]
set -euo pipefail

scc_VERSION="${1:-}"
BUILD_VERSION="${2:-}"
ARCH="${3:-all}"

if [ -z "$scc_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <scc_version> <build_version> [architecture]" >&2
    echo "Example: $0 4.1.0 1 all" >&2
    echo "Supported architectures: amd64, arm64, i386, all" >&2
    exit 1
fi

# Debian architecture -> upstream asset arch (scc_Linux_<x>.tar.gz)
get_upstream_arch() {
    case "$1" in
        amd64) echo "x86_64" ;;
        arm64) echo "arm64" ;;
        i386)  echo "i386" ;;
        *) echo "" ;;
    esac
}

# Download and unpack scc_Linux_<x>.tar.gz (flat: scc, LICENSE, README.md)
# into scc-linux-<arch>/.
fetch() {
    local arch=$1 up dir
    up=$(get_upstream_arch "$arch")
    dir="scc-linux-${arch}"
    rm -rf "$dir" && mkdir "$dir"
    if ! wget -q "https://github.com/boyter/scc/releases/download/v${scc_VERSION}/scc_Linux_${up}.tar.gz" -O "$dir.tar.gz"; then
        echo "❌ Failed to download scc_Linux_${up}.tar.gz" >&2
        return 1
    fi
    tar -xzf "$dir.tar.gz" -C "$dir"
    rm -f "$dir.tar.gz"
    if [ ! -f "$dir/scc" ]; then
        echo "❌ Unexpected tarball layout: scc not found in scc_Linux_${up}.tar.gz" >&2
        return 1
    fi
}

# Completions are the same for every arch: generate them once with a binary
# this host can run.
generate_completions() {
    local host_arch
    case "$(uname -m)" in
        x86_64) host_arch=amd64 ;;
        aarch64) host_arch=arm64 ;;
        *) echo "❌ Can't generate completions on $(uname -m)" >&2; return 1 ;;
    esac
    fetch "$host_arch"
    rm -rf completions && mkdir completions
    "scc-linux-${host_arch}/scc" completion bash > completions/scc
    "scc-linux-${host_arch}/scc" completion fish > completions/scc.fish
    "scc-linux-${host_arch}/scc" completion zsh  > completions/_scc
    grep -q '^#compdef scc' completions/_scc
    rm -rf "scc-linux-${host_arch}"
}

build_architecture() {
    local build_arch=$1
    local dir="scc-linux-${build_arch}"
    if [ -z "$(get_upstream_arch "$build_arch")" ]; then
        echo "❌ Unsupported architecture: $build_arch (scc-debian ships amd64, arm64, i386)" >&2
        return 1
    fi

    echo "Building for architecture: $build_arch"
    fetch "$build_arch"
    cp -r completions "$dir/completions"

    # One package for every suite; ~gaofn keeps it below a distro's own build.
    FULL_VERSION="${scc_VERSION}-${BUILD_VERSION}~gaofn_${build_arch}"
    echo "  Building $FULL_VERSION"

    docker build . -t "scc-$build_arch" \
        --build-arg scc_VERSION="$scc_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg SCC_RELEASE="$dir"

    id="$(docker create "scc-$build_arch")"
    docker cp "$id:/scc_$FULL_VERSION.deb" - > "./scc_$FULL_VERSION.deb"
    docker rm "$id" > /dev/null
    # docker cp streams a tar; unpacking it leaves the real .deb in place (trap 5)
    tar -xf "./scc_$FULL_VERSION.deb"

    rm -rf "$dir"
    echo "✅ Successfully built for $build_arch"
}

generate_completions

if [ "$ARCH" = "all" ]; then
    # Upstream publishes x86_64, arm64 and i386 Linux builds.
    for build_arch in amd64 arm64 i386; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="
        build_architecture "$build_arch"
        echo ""
    done
    echo "🎉 All architectures built successfully!"
    ls -la scc_*.deb
else
    build_architecture "$ARCH"
fi
rm -rf completions
