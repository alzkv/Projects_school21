#!/usr/bin/env bash
set -euo pipefail

: "${RUNNER_TOKEN:?Set RUNNER_TOKEN to a GitLab runner authentication or registration token}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHART_VERSION="${CHART_VERSION:-0.89.1}"

kubectl create namespace gitlab-runner --dry-run=client -o yaml | kubectl apply -f -
if [[ "$RUNNER_TOKEN" == glrt-* ]]; then
  AUTH_TOKEN="$RUNNER_TOKEN"
  REGISTRATION_TOKEN=""
else
  AUTH_TOKEN=""
  REGISTRATION_TOKEN="$RUNNER_TOKEN"
fi

kubectl -n gitlab-runner create secret generic gitlab-runner-secret \
  --from-literal=runner-token="$AUTH_TOKEN" \
  --from-literal=runner-registration-token="$REGISTRATION_TOKEN" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f "$SCRIPT_DIR/rbac.yaml"
helm repo add gitlab https://charts.gitlab.io
helm repo update
helm upgrade --install gitlab-runner gitlab/gitlab-runner \
  --version "$CHART_VERSION" \
  --namespace gitlab-runner \
  --values "$SCRIPT_DIR/values.yaml" \
  --wait \
  --timeout 5m

kubectl rollout status deployment/gitlab-runner -n gitlab-runner --timeout=300s

if [[ -n "$REGISTRATION_TOKEN" ]]; then
  RUNNER_POD="$(kubectl get pods -n gitlab-runner \
    -l app=gitlab-runner \
    -o jsonpath='{.items[0].metadata.name}')"
  AUTH_TOKEN="$(kubectl exec -n gitlab-runner "$RUNNER_POD" -- \
    awk -F ' = ' '/^[[:space:]]*token = / {gsub(/"/, "", $2); print $2; exit}' \
    /home/gitlab-runner/.gitlab-runner/config.toml)"
  : "${AUTH_TOKEN:?Runner registered, but its authentication token was not found}"

  kubectl -n gitlab-runner create secret generic gitlab-runner-secret \
    --from-literal=runner-token="$AUTH_TOKEN" \
    --from-literal=runner-registration-token="" \
    --dry-run=client -o yaml | kubectl apply -f -
  kubectl rollout restart deployment/gitlab-runner -n gitlab-runner
  kubectl rollout status deployment/gitlab-runner -n gitlab-runner --timeout=300s
fi
