#!/usr/bin/env bash
# Publishes the platform's Postgres API shape from a 'producers' workspace and binds it
# into a tenant's workspace. Afterwards the tenant can create Postgres objects in kcp.
# They are stored, not fulfilled: nothing here carries them to the cluster that runs databases.
# Usage: platform/kcp/publish-api.sh <tenant>   e.g. team-a
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
[ "$#" -eq 1 ] || die "usage: $0 <tenant>"
readonly tenant=$1

export KUBECONFIG="$HOME/kcp-data/admin.kubeconfig"
[ -f "$KUBECONFIG" ] || die "$KUBECONFIG not found (run platform/kcp/start-kcp.sh first)"
base=$(kubectl config view -o jsonpath='{.clusters[?(@.name=="root")].cluster.server}')
base=${base%/clusters/root}
[ -n "$base" ] || die "no 'root' cluster in $KUBECONFIG"
# One --server flag per workspace; an array keeps each flag one word.
producers=(--server="$base/clusters/root:producers")
tenant_ws=(--server="$base/clusters/root:$tenant")

cat <<'EOF' | kubectl apply -f -
apiVersion: tenancy.kcp.io/v1alpha1
kind: Workspace
metadata:
  name: producers
EOF
kubectl wait workspace producers --for=jsonpath='{.status.phase}'=Ready --timeout=60s

# Hand-written copy of apis/postgres/xrd.yaml without defaults, storage pattern and status: keep in step.
# kcp names a schema <prefix>.<plural>.<group>; the v1 prefix is not the API version.
cat <<'EOF' | kubectl "${producers[@]}" apply -f -
apiVersion: apis.kcp.io/v1alpha1
kind: APIResourceSchema
metadata:
  name: v1.postgres.platform.ibtisam-iq.com
spec:
  group: platform.ibtisam-iq.com
  names: {kind: Postgres, listKind: PostgresList, plural: postgres, singular: postgres}
  scope: Namespaced
  versions:
  - name: v1alpha1
    served: true
    storage: true
    schema:
      type: object
      properties:
        spec:
          type: object
          properties:
            parameters:
              type: object
              properties:
                size: {type: string, enum: [small, medium]}
                storage: {type: string}
---
apiVersion: apis.kcp.io/v1alpha1
kind: APIExport
metadata:
  name: platform.ibtisam-iq.com
spec:
  latestResourceSchemas: [v1.postgres.platform.ibtisam-iq.com]
EOF

cat <<'EOF' | kubectl "${tenant_ws[@]}" apply -f -
apiVersion: apis.kcp.io/v1alpha1
kind: APIBinding
metadata:
  name: platform
spec:
  reference:
    export:
      path: root:producers
      name: platform.ibtisam-iq.com
EOF
kubectl "${tenant_ws[@]}" wait apibinding platform --for=jsonpath='{.status.phase}'=Bound --timeout=60s
kubectl "${tenant_ws[@]}" api-resources --api-group=platform.ibtisam-iq.com
