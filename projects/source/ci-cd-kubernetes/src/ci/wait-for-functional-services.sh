#!/bin/sh
set -eu

namespace="ci-test"
session_url="http://session-service.${namespace}.svc.cluster.local:8081/api/v1/auth/authorize"
gateway_url="http://gateway-service.${namespace}.svc.cluster.local:8087/api/v1/gateway/hotels"

wait_for_url() {
  name="$1"
  url="$2"
  header="${3:-}"
  attempt=1

  while [ "$attempt" -le 60 ]; do
    if [ -n "$header" ]; then
      if curl --fail --silent --show-error --output /dev/null -H "$header" "$url"; then
        echo "$name is ready"
        return 0
      fi
    elif curl --fail --silent --show-error --output /dev/null "$url"; then
      echo "$name is ready"
      return 0
    fi

    echo "Waiting for $name ($attempt/60)"
    attempt=$((attempt + 1))
    sleep 5
  done

  echo "$name did not become ready: $url" >&2
  kubectl logs -n "$namespace" "deployment/$name" --tail=100 || true
  return 1
}

wait_for_url "session-service" "$session_url" "authorization: Basic VXNlcjpxd2VydHk="
wait_for_url "gateway-service" "$gateway_url"
