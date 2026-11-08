#!/usr/bin/env bash
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work="$repo/work"
mkdir -p "$work"/{BUILD,BUILDROOT,RPMS,SRPMS,SOURCES,SPECS}
cp "$repo"/SOURCES/* "$work/SOURCES/"
archive="$work/SOURCES/linux-7.4-rc1.tar.gz"
if [[ -n ${KERNEL_SOURCE:-} ]]; then
    cp -- "$KERNEL_SOURCE" "$archive"
elif [[ ! -f "$archive" ]]; then
    curl --fail --location --retry 3 --output "$archive" \
        https://git.kernel.org/torvalds/t/linux-7.4-rc1.tar.gz
fi
printf '%s  %s\n' \
    ba2c8788888a4f2e4b8895f377d924aff463954f636bb491fe4199d1f7c4a8c2dc746fdfe08c3314135afec8b283ab6b41542dcc571dc53c365c45f9842865a7 \
    "$archive" | sha512sum --check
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
