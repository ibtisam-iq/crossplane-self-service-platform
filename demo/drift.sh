#!/usr/bin/env bash
# Shows Crossplane putting back what someone changed by hand.
# Usage: demo/drift.sh [<tenant>]   default: team-a
set -euo pipefail

readonly TENANT=${1:-team-a}
readonly WAIT_SECONDS=120

die() { echo "error: $*" >&2; exit 1; }
# wait_for <description> <test command...>: retries once a second, gives up after WAIT_SECONDS.
# Prints how long it took, so the output is the measurement.
wait_for() {
  local description=$1; shift
  local start; start=$(date +%s)
  until "$@" >/dev/null 2>&1; do
    [ $(( $(date +%s) - start )) -lt "$WAIT_SECONDS" ] || die "not $description after ${WAIT_SECONDS}s"
    sleep 1
  done
  echo "$description after $(( $(date +%s) - start ))s"
}
pods_quota() { kubectl -n "$TENANT" get resourcequota tenant-quota -o jsonpath='{.spec.hard.pods}'; }
quota_is() { test "$(pods_quota)" = "$1"; }

# Crossplane repairs both changes; Argo CD manages only the Tenant, not what it composes.
echo "== Delete the tenant's default-deny NetworkPolicy"
kubectl -n "$TENANT" delete networkpolicy default-deny-cross-tenant
wait_for "restored" kubectl -n "$TENANT" get networkpolicy default-deny-cross-tenant

# The value the platform set (10 for small, 20 for medium), read before changing it
want=$(pods_quota)
[ -n "$want" ] || die "no pods limit on $TENANT/tenant-quota"
echo "== Raise the pod quota by hand from $want to 99"
kubectl -n "$TENANT" patch resourcequota tenant-quota --type merge -p '{"spec":{"hard":{"pods":"99"}}}'
wait_for "reverted to $want" quota_is "$want"
