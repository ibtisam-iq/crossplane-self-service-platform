#!/usr/bin/env bash
# Proves the Tenant API's guarantees with DebugBox (mibtisam/debugbox:lite-1.2.0).
# Exits 0 only when every check passes, so it can gate a pipeline as well as a demo.
# Usage: demo/isolation.sh [<tenant> <other-tenant>]   default: team-a team-b
set -uo pipefail   # no -e: a failed check must be counted, not stop the script

readonly TENANT=${1:-team-a}
readonly OTHER=${2:-team-b}
readonly GROUP="$TENANT-admins"
readonly IMAGE=mibtisam/debugbox:lite-1.2.0
failed=0

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; failed=1; }
# check <description> <test command...>: PASS when the test command succeeds.
check() {
  local description=$1; shift
  if "$@"; then pass "$description"; else fail "$description"; fi
}

echo "== RBAC: what can $GROUP do in $TENANT?"
# Impersonation: alice does not have to exist, the group decides.
can() { kubectl auth can-i "$@" -n "$TENANT" --as=alice --as-group="$GROUP"; }
check "can create postgres"           test "$(can create postgres.platform.ibtisam-iq.com)" = yes
check "can create deployments"        test "$(can create deployments)" = yes
check "cannot delete networkpolicies" test "$(can delete networkpolicies)" = no
check "cannot patch resourcequotas"   test "$(can patch resourcequotas)" = no
check "cannot read $OTHER"            test "$(kubectl auth can-i get pods -n "$OTHER" --as=alice --as-group="$GROUP")" = no

echo "== Network: start a web server in $OTHER and a DebugBox in each tenant"
if ! kubectl -n "$OTHER" get deploy web >/dev/null 2>&1; then
  kubectl -n "$OTHER" create deployment web --image=nginx:alpine --port=80
  kubectl -n "$OTHER" expose deployment web --port=80
fi
# debugbox stays after the run: demo/rotate.sh sends its probes from it.
for ns in "$TENANT" "$OTHER"; do
  kubectl -n "$ns" get deploy debugbox >/dev/null 2>&1 \
    || kubectl -n "$ns" create deployment debugbox --image="$IMAGE" -- sleep infinity
done
kubectl -n "$OTHER" rollout status deploy/web --timeout=120s >/dev/null
for ns in "$TENANT" "$OTHER"; do
  kubectl -n "$ns" rollout status deploy/debugbox --timeout=120s >/dev/null
done

# HTTP status from inside a namespace; 000 means no HTTP response, here normally the 4-second timeout.
code() { kubectl -n "$1" exec deploy/debugbox -- curl -s -m 4 -o /dev/null -w '%{http_code}' "$2"; }
# Control: the server answers, so 000 in the next check means blocked, not broken.
check "$OTHER reaches its own web (200)"  test "$(code "$OTHER" "http://web.$OTHER.svc.cluster.local")" = 200
check "$TENANT blocked from $OTHER (timeout)" test "$(code "$TENANT" "http://web.$OTHER.svc.cluster.local")" = 000
# Also 000 when OpenBao is down, so check that the ExternalSecrets are synced.
check "$TENANT blocked from OpenBao (timeout)" test "$(code "$TENANT" http://openbao.openbao.svc:8200/v1/sys/health)" = 000

exit "$failed"
