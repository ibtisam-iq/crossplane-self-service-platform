#!/usr/bin/env bash
# Configures OpenBao for the platform. Idempotent: dev mode is in-memory, so after any
# openbao-0 restart re-run it, then run seed.sh for every database.
#   - KV v2 engine at tenants/
#   - Kubernetes auth method (OpenBao verifies ServiceAccount tokens via TokenReview)
#   - one policy + one role per tenant, bound to that tenant's secrets-reader ServiceAccount
# Usage: platform/openbao/setup.sh <tenant> [<tenant> ...]   e.g. team-a team-b
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
[ "$#" -ge 1 ] || die "usage: $0 <tenant> [<tenant> ...]"

token=$(kubectl -n platform-system get secret openbao-dev-values -o jsonpath='{.data.token}' | base64 -d)
[ -n "$token" ] || die "secret platform-system/openbao-dev-values has no token (run bootstrap/secrets.sh)"
# Runs in the pod over loopback, so the policy that admits only External Secrets does not apply.
bao() { kubectl -n openbao exec -i openbao-0 -- env BAO_ADDR=http://127.0.0.1:8200 BAO_TOKEN="$token" bao "$@"; }

# Read each list into a variable first: 'cmd | grep -q' under pipefail can fail by itself
# when grep exits early, and the script would then try to enable an engine that exists.
engines=$(bao secrets list)
grep -q '^tenants/' <<<"$engines" || bao secrets enable -path=tenants kv-v2
methods=$(bao auth list)
grep -q '^kubernetes/' <<<"$methods" || bao auth enable kubernetes
# No CA or reviewer token needed: OpenBao checks tokens with its own pod's ServiceAccount.
bao write auth/kubernetes/config kubernetes_host="https://kubernetes.default.svc:443" >/dev/null

for tenant in "$@"; do
  # One static policy each: a templated one needs the auth mount accessor, which a restart changes.
  # kv-v2 keeps values under data/ and version history under metadata/, so both paths are listed.
  printf 'path "tenants/data/%s/*" { capabilities = ["read"] }\npath "tenants/metadata/%s/*" { capabilities = ["read", "list"] }\n' "$tenant" "$tenant" \
    | bao policy write "tenant-$tenant" - >/dev/null
  bao write "auth/kubernetes/role/tenant-$tenant" \
    bound_service_account_names=secrets-reader \
    bound_service_account_namespaces="$tenant" \
    policies="tenant-$tenant" ttl=1h >/dev/null
  echo "configured tenant $tenant"
done
