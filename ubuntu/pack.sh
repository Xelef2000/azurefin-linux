#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
podman run --rm --network none -e JOBS="${JOBS:-14}" -v "$PWD:/src:Z" localhost/azurefin74-build:fc44 bash /src/ubuntu/stage.sh
podman run --rm --network none -v "$PWD:/src:Z" docker.io/library/ubuntu:26.04 bash /src/ubuntu/package.sh
# Ship only the inputs needed for a source rebuild. Never archive BUILD.
dist=work/ubuntu/dist
source_name=azurefin-linux-7.4.0-2.0.16ubuntu1-source.tar
tar -cf "$dist/$source_name" --transform='s,^,azurefin-linux-7.4/,' \
    Containerfile.build .containerignore kernel-azurefin.spec SOURCES \
    scripts/make-srpm.sh ubuntu/*.sh ubuntu/README.md \
    work/ubuntu/SOURCES/linux-7.4.tar.xz work/ubuntu/SOURCES/v4l2loopback-0.15.3.tar.gz
(cd "$dist" && sha256sum "$source_name" >> SHA256SUMS && sha256sum -c SHA256SUMS)
