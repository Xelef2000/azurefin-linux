#!/usr/bin/env bash
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work="$repo/work"
mkdir -p "$work"/{BUILD,BUILDROOT,RPMS,SRPMS,SOURCES,SPECS}
cp "$repo"/SOURCES/* "$work/SOURCES/"
source_commit=557ed1f34df3fe9abe544955d672da28898b1311
archive="$work/SOURCES/$source_commit.tar.gz"
if [[ -n ${KERNEL_SOURCE:-} ]]; then
    cp -- "$KERNEL_SOURCE" "$archive"
elif [[ ! -f "$archive" ]]; then
    curl --fail --location --retry 3 --output "$archive" \
        "https://github.com/ProgrammerIn-wonderland/ELLX-Kernel/archive/$source_commit.tar.gz"
fi
printf '%s  %s\n' \
    9f1bfabb1dd9a9d248b1019f8675c4331e16ef9b4cb209e2f512e15f192bf0d2c521c7c298fbfaa2830a1a63db3f9696db61442b29f2f4b31b13730d0cf9836d \
    "$archive" | sha512sum --check
spec="$repo/kernel-azurefin.spec"
if [[ -n ${RPM_RELEASE:-} ]]; then
    [[ $RPM_RELEASE =~ ^[0-9]+(\.[0-9]+)*$ ]] || {
        echo "RPM_RELEASE must contain only dot-separated numbers" >&2; exit 2;
    }
    # Command-line macros are not carried inside an SRPM. Persist the release
    # in its spec so COPR/mock rebuilds produce the same binary NEVRA.
    spec="$work/SPECS/kernel-azurefin.spec"
    sed -E "s/^Release:.*/Release: $RPM_RELEASE%{?dist}/" \
        "$repo/kernel-azurefin.spec" > "$spec"
fi
rpmbuild -bs --target aarch64 --define "_topdir $work" \
    "$spec"
