#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
KUBECONFIG_PATH="${KUBECONFIG_PATH:-$HOME/.kube/do13-config}"

mkdir -p "$(dirname "$KUBECONFIG_PATH")"
cd "$INFRA_DIR"

APPIMAGE_EXTRACT_AND_RUN=1 vagrant ssh manager01 \
  -c "sudo cat /etc/rancher/k3s/k3s.yaml" \
  | sed 's#https://127.0.0.1:6443#https://192.168.58.10:6443#' \
  > "$KUBECONFIG_PATH"

chmod 600 "$KUBECONFIG_PATH"
echo "Kubeconfig written to $KUBECONFIG_PATH"
echo "export KUBECONFIG=$KUBECONFIG_PATH"
