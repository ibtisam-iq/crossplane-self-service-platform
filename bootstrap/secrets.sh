#!/usr/bin/env bash
# Creates the only secret the platform needs before Crossplane can install OpenBao:
# a random dev root token. It never touches Git. Safe to re-run: an existing secret is kept.
# Usage: bootstrap/secrets.sh
set -euo pipefail

readonly NAMESPACE=platform-system
readonly SECRET=openbao-dev-values

die() { echo "error: $*" >&2; exit 1; }
for cmd in kubectl openssl; do
  command -v "$cmd" >/dev/null || die "$cmd is not installed"
done

kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

if ! kubectl -n "$NAMESPACE" get secret "$SECRET" >/dev/null 2>&1; then
  # The chart's default dev token is the word "root", so a random one replaces it.
  token=$(openssl rand -hex 16)
  # A private temporary file, removed on any exit, so the token never stays on disk.
  values=$(mktemp)
  trap 'rm -f "$values"' EXIT
  chmod 600 "$values"
  printf 'server:\n  dev:\n    devRootToken: "%s"\n' "$token" > "$values"
  # Two keys: values.yaml feeds the OpenBao Release, token is read by setup.sh and seed.sh.
  kubectl -n "$NAMESPACE" create secret generic "$SECRET" \
    --from-file=values.yaml="$values" \
    --from-literal=token="$token"
fi
echo "OpenBao dev token stored in secret $NAMESPACE/$SECRET (key: token)"
