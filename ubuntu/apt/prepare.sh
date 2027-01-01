#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${APT_SIGNER:?Set APT_SIGNER to the full fingerprint of a dedicated signing key}"
[[ $APT_SIGNER =~ ^[A-F0-9]{40}$ ]]
base=${APT_BASE:-https://xelef2000.github.io/azurefin-linux}
dist="$PWD/work/ubuntu/dist"
out="$PWD/work/apt"
mkdir -p "$out"
site=$(mktemp -d "$out/site.XXXXXXXX")
chmod 755 "$site"
podman run --rm --network none -v "$dist:/dist:ro,Z" -v "$site:/site:Z" \
    -v "$PWD/ubuntu/apt:/scripts:ro,Z" docker.io/library/ubuntu:26.04 bash /scripts/index.sh
cd "$site"
gpg --batch --export-options export-minimal --export "$APT_SIGNER" > azurefin-archive-keyring.gpg
test -s azurefin-archive-keyring.gpg
cat > azurefin.sources <<END
Types: deb
URIs: ${base%/}/
Suites: resolute-testing
Components: main
Architectures: arm64
Signed-By: /etc/apt/keyrings/azurefin-archive-keyring.gpg
END
touch .nojekyll
sed "s/@FINGERPRINT@/$APT_SIGNER/g" "$OLDPWD/ubuntu/apt/index.html" > index.html
sign=(gpg --batch --local-user "$APT_SIGNER" --digest-algo SHA256)
cp "$dist/SHA256SUMS" .
"${sign[@]}" --armor --detach-sign SHA256SUMS
cd dists/resolute-testing
"${sign[@]}" --clearsign --output InRelease Release
"${sign[@]}" --armor --detach-sign --output Release.gpg Release
gpgv --keyring "$site/azurefin-archive-keyring.gpg" InRelease
gpgv --keyring "$site/azurefin-archive-keyring.gpg" Release.gpg Release
ln -sfnT "${site##*/}" "$out/current"
echo "$site"
