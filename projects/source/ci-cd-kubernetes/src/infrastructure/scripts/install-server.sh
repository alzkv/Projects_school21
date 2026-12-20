#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="192.168.58.10"
TOKEN_FILE="/vagrant/.cluster/node-token"

apt-get update -qq
apt-get install -y curl ca-certificates
mkdir -p "$(dirname "$TOKEN_FILE")"

if [[ ! -s "$TOKEN_FILE" ]]; then
  openssl rand -hex 32 > "$TOKEN_FILE"
fi

curl -sfL https://get.k3s.io | \
  K3S_TOKEN="$(cat "$TOKEN_FILE")" \
  INSTALL_K3S_EXEC="server --node-ip ${MASTER_IP} --advertise-address ${MASTER_IP} --flannel-iface enp0s8 --write-kubeconfig-mode 0644 --disable traefik" \
  sh -

systemctl enable --now k3s
until kubectl get nodes >/dev/null 2>&1; do sleep 3; done
kubectl get nodes -o wide
