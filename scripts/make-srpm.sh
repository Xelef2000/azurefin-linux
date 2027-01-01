#!/usr/bin/env bash
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work="${AZUREFIN_WORK:-$repo/work}"
mkdir -p "$work"/{BUILD,BUILDROOT,RPMS,SRPMS,SOURCES,SPECS}
cp "$repo"/SOURCES/* "$work/SOURCES/"
archive="$work/SOURCES/linux-7.4.tar.xz"
if [[ -n ${KERNEL_SOURCE:-} ]]; then
    cp -- "$KERNEL_SOURCE" "$archive"
elif [[ ! -f "$archive" ]]; then
    curl --fail --location --retry 3 --output "$archive" \
        https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.4.tar.xz
fi
printf '%s  %s\n' \
    59e4a4492710120c2bbbb4308a230137d40e5c3addfda656ef443153f02c5db6 \
    "$archive" | sha256sum --check
spec="$repo/kernel-azurefin.spec"
loopback="$work/SOURCES/v4l2loopback-0.15.3.tar.gz"
if [[ ! -f "$loopback" ]]; then
    git init "$work/loopback-upstream"
    git -C "$work/loopback-upstream" fetch --depth=1 \
        https://github.com/v4l2loopback/v4l2loopback.git \
        a7e4a4dea36187ad3550c797d647bcc50faced42
    git -C "$work/loopback-upstream" archive --format=tar.gz \
        --prefix=v4l2loopback-0.15.3/ a7e4a4dea36187ad3550c797d647bcc50faced42 > "$loopback"
fi
printf '%s  %s\n' \
    26b83ab787ead3a9381c555453e3e5f72d212fc581c2dcac85e061b4cddf0f80 \
    "$loopback" | sha256sum --check
if [[ ${1:-} == --sources-only ]]; then exit 0; fi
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
