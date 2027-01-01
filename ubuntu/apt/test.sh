#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
site=$(realpath work/apt/current)
opts=(--network none)
if [[ ${1:-} == live ]]; then
    install -m644 /etc/ssl/certs/ca-certificates.crt work/apt/ca.pem
    opts=(-v "$PWD/work/apt/ca.pem:/etc/ssl/certs/ca-certificates.crt:ro,Z")
fi
podman run --rm "${opts[@]}" -v "$site:/site:ro,Z" -v "$PWD/work/apt/status:/status:ro,Z" \
    -e MODE="${1:-local}" docker.io/library/ubuntu:26.04 bash -ec '
    mkdir -p /etc/apt/keyrings /tmp/sources /tmp/download
    install -m644 /site/azurefin-archive-keyring.gpg /etc/apt/keyrings/
    cp /site/azurefin.sources /tmp/sources/
    if [[ $MODE == live ]]; then echo "Acquire::https::CaInfo \"/etc/ssl/certs/ca-certificates.crt\";" > /etc/apt/apt.conf.d/98ca; fi
    if [[ $MODE != live ]]; then
        sed -i "s|^URIs:.*|URIs: file:/site/|" /tmp/sources/azurefin.sources
    fi
    cat > /etc/apt/apt.conf.d/99test <<CONF
APT::Architecture "arm64";
APT::Architectures { "arm64"; };
Dir::Etc::sourceparts "/tmp/sources";
Dir::Etc::sourcelist "-";
Dir::State::status "/status";
APT::Update::Error-Mode "any";
CONF
    apt-get update
    apt-cache policy linux-azurefin-romulus13
    apt-get -s install linux-azurefin-romulus13 | tee /tmp/plan
    grep -q "^Inst linux-image-.*azurefin" /tmp/plan
    grep -q "^Inst linux-azurefin-romulus13 " /tmp/plan
    if grep -q "^Remv " /tmp/plan; then exit 1; fi
    cd /tmp/download
    chown _apt .
    apt-get download linux-azurefin-romulus13 "$(awk "/^Inst linux-image-/{print \$2}" /tmp/plan)"
    for file in /site/pool/main/a/azurefin/*.deb; do cmp "$file" "${file##*/}"; done
    '
