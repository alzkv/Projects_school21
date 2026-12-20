#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="192.168.58.10"
TOKEN_FILE="/vagrant/.cluster/node-token"
NODE_IP="$(ip -4 addr show enp0s8 | awk '/inet / {print $2}' | cut -d/ -f1)"

apt-get update -qq
apt-get install -y curl ca-certificates

for _ in $(seq 1 120); do
  [[ -s "$TOKEN_FILE" ]] && break
  sleep 2
done

if [[ ! -s "$TOKEN_FILE" ]]; then
  echo "K3s token was not created by manager01" >&2
  exit 1
fi

curl -sfL https://get.k3s.io | \
  K3S_URL="https://${MASTER_IP}:6443" \
  K3S_TOKEN="$(cat "$TOKEN_FILE")" \
  INSTALL_K3S_EXEC="agent --node-ip ${NODE_IP} --flannel-iface enp0s8" \
  sh -

systemctl enable --now k3s-agent
