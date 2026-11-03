#!/usr/bin/env bash
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work="$repo/work"
mkdir -p "$work"/{BUILD,BUILDROOT,RPMS,SRPMS,SOURCES,SPECS}
cp "$repo"/SOURCES/* "$work/SOURCES/"
archive="$work/SOURCES/linux-7.2.tar.gz"
if [[ -n ${KERNEL_SOURCE:-} ]]; then
    cp -- "$KERNEL_SOURCE" "$archive"
elif [[ ! -f "$archive" ]]; then
    curl --fail --location --retry 3 --output "$archive" \
        https://git.kernel.org/torvalds/t/linux-7.2.tar.gz
fi
printf '%s  %s\n' \
    52d5aa7f94f6aa6141debf4ceb4fc7a2e75505a7cd38b8854e501be83c2b57863020f463f2fdb2fc93667e6cfe13274d077e5207a611e4797bd9404ee0e64c58 \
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
