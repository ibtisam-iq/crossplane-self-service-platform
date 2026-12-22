#!/usr/bin/env bash
# Rotates one tenant database password end to end and measures it:
# OpenBao -> ESO -> Secret -> (CNPG ALTER ROLE + Reloader rollout) -> app healthy again.
# Exits non-zero if the sync or the rollout times out. Read the login and probe lines yourself.
# Usage: demo/rotate.sh [<tenant> <database> <deployment>]   default: team-a orders inventory
set -euo pipefail
cd "$(dirname "$0")/.." || exit 1

readonly NS=${1:-team-a}
readonly DB=${2:-orders}
readonly APP=${3:-inventory}
readonly SECRET="$DB-credentials"
readonly WAIT_SECONDS=180
# One probe a second, and the script waits for all of them: at least 90 seconds.
readonly PROBES=90

die() { echo "error: $*" >&2; exit 1; }
elapsed() { echo "t+$(( $(date +%s) - t0 ))s"; }
password() { kubectl -n "$NS" get secret "$SECRET" -o jsonpath='{.data.password}' | base64 -d; }
newest_rs() { kubectl -n "$NS" get rs -l "app=$APP" --sort-by=.metadata.creationTimestamp -o name | tail -1; }
# wait_until <what> <test command...>: retries once a second, fails after WAIT_SECONDS.
wait_until() {
  local what=$1; shift
  until "$@"; do
    [ $(( $(date +%s) - t0 )) -lt "$WAIT_SECONDS" ] || die "timed out waiting for: $what"
    sleep 1
  done
}
changed() { test "$($1)" != "$2"; }

old=$(password)
old_rs=$(newest_rs)
# The database's current primary pod, found by CNPG's labels instead of assuming "<db>-1".
db_pod=$(kubectl -n "$NS" get pod -l "cnpg.io/cluster=$DB,cnpg.io/instanceRole=primary" -o name | head -1)
[ -n "$db_pod" ] || die "no primary pod for database $DB in $NS"

# Probe /health from inside the tenant, PROBES times; a slower rotation outlasts the probe.
# Needs the debugbox Deployment that demo/isolation.sh creates.
probe_out=$(mktemp)
kubectl -n "$NS" exec deploy/debugbox -- sh -c "i=0; f=0; while [ \$i -lt $PROBES ]; do c=\$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://$APP/health); [ \"\$c\" = 200 ] || f=\$((f+1)); i=\$((i+1)); sleep 1; done; echo \"probe: \$i requests, \$f failed\"" > "$probe_out" 2>&1 &
probe_pid=$!
# On any exit, stop the probe if it is still running and remove its output file.
trap 'kill "$probe_pid" 2>/dev/null || true; rm -f "$probe_out"' EXIT

t0=$(date +%s)
./platform/openbao/seed.sh "$NS" "$DB"
# Fetch now instead of waiting up to a minute for ESO's refresh.
kubectl -n "$NS" annotate externalsecret "$SECRET" force-sync="$(date +%s)" --overwrite >/dev/null

wait_until "ESO to update $SECRET" changed password "$old"
echo "$(elapsed)  Secret updated by ESO"
new=$(password)

wait_until "Reloader to start a rollout of $APP" changed newest_rs "$old_rs"
echo "$(elapsed)  Reloader started a rollout"

kubectl -n "$NS" rollout status "deploy/$APP" --timeout="${WAIT_SECONDS}s" >/dev/null \
  || die "rollout of $APP did not finish; see: kubectl -n $NS get deploy $APP -o jsonpath='{.status.conditions}'"
echo "$(elapsed)  rollout complete, all pods ready"

# One login attempt with a given password; prints psql's last line (1 on success).
try() { kubectl -n "$NS" exec "$db_pod" -c postgres -- sh -c "PGPASSWORD='$1' psql 'host=$DB-rw user=app dbname=app sslmode=require' -tAc 'select 1'" 2>&1 | tail -1; }
echo "new password login: $(try "$new")"
echo "old password login: $(try "$old")"
wait "$probe_pid"; cat "$probe_out"
