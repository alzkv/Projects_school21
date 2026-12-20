#!/bin/sh

# Test jobs may run in projects where GitLab CI/CD variables are unavailable.
# Generate an ephemeral RSA pair without overriding explicitly supplied secrets.
if [ -z "${PRIVATE_KEY:-}" ] || [ -z "${PUBLIC_KEY:-}" ]; then
  key_dir="${TMPDIR:-/tmp}/do13-ci-keys"
  mkdir -p "$key_dir"

  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 \
    -out "$key_dir/private.pem" >/dev/null 2>&1

  PRIVATE_KEY="$(
    openssl pkcs8 -topk8 -nocrypt \
      -in "$key_dir/private.pem" -outform DER \
      | base64 | tr -d '\n'
  )"
  PUBLIC_KEY="$(
    openssl pkey -in "$key_dir/private.pem" -pubout -outform DER \
      | base64 | tr -d '\n'
  )"
  export PRIVATE_KEY PUBLIC_KEY

  echo "Generated an ephemeral RSA key pair for this test job"
fi
