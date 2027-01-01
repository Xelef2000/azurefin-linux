#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
bash scripts/make-srpm.sh
podman run --rm --name azurefin74-compile -v "$PWD:/src:Z" -w /src localhost/azurefin74-build:fc44 rpmbuild -bb --target aarch64 --nodeps --define '_topdir /src/work' --define '_smp_mflags -j14' kernel-azurefin.spec
