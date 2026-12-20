#!/usr/bin/env sh
set -eu

SA_DIR=/var/run/secrets/kubernetes.io/serviceaccount
KUBE_DIR="${HOME}/.kube"
mkdir -p "$KUBE_DIR"

kubectl config set-cluster in-cluster \
  --server="https://${KUBERNETES_SERVICE_HOST}:${KUBERNETES_SERVICE_PORT}" \
  --certificate-authority="$SA_DIR/ca.crt" \
  --embed-certs=true
kubectl config set-credentials gitlab-runner --token="$(cat "$SA_DIR/token")"
kubectl config set-context in-cluster \
  --cluster=in-cluster \
  --user=gitlab-runner \
  --namespace=gitlab-runner
kubectl config use-context in-cluster
