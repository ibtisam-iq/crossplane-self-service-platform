#!/usr/bin/env bash
# Writes (or rotates) a database password into OpenBao for one tenant database.
# Hex passwords only: no characters that would need URL-encoding in a connection string.
# Usage: platform/openbao/seed.sh <tenant> <database-name>   e.g. team-a orders
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
[ "$#" -eq 2 ] || die "usage: $0 <tenant> <database-name>"
readonly tenant=$1 db=$2

token=$(kubectl -n platform-system get secret openbao-dev-values -o jsonpath='{.data.token}' | base64 -d)
[ -n "$token" ] || die "secret platform-system/openbao-dev-values has no token (run bootstrap/secrets.sh)"
password=$(openssl rand -hex 24)

kubectl -n openbao exec -i openbao-0 -- env BAO_ADDR=http://127.0.0.1:8200 BAO_TOKEN="$token" \
  bao kv put "tenants/$tenant/$db" username=app password="$password" >/dev/null
echo "wrote tenants/$tenant/$db (new password, $(date -u +%T) UTC)"
