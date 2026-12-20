#!/usr/bin/env sh
set -eu

KUBECTL_VERSION="v1.35.5"
HELM_VERSION="v3.20.1"

apk add --no-cache bash curl ca-certificates openssl nodejs npm
curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
  -o /usr/local/bin/kubectl
chmod +x /usr/local/bin/kubectl
curl -fsSL "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" \
  | tar -xz -C /tmp
install -m 0755 /tmp/linux-amd64/helm /usr/local/bin/helm
