#!/usr/bin/env bash
# Gives provider-kubernetes a second target: the kcp root workspace.
# Crossplane can then create kcp objects (Workspaces, APIBindings) as composed resources.
# Re-run after every kcp start: it copies kcp's current admin credentials into the Secret.
# Usage: platform/kcp/connect-crossplane.sh
set -euo pipefail

readonly KUBECONFIG_FILE="$HOME/kcp-data/admin.kubeconfig"

die() { echo "error: $*" >&2; exit 1; }
[ -f "$KUBECONFIG_FILE" ] || die "$KUBECONFIG_FILE not found (run platform/kcp/start-kcp.sh first)"

# This kubeconfig has full kcp admin rights.
# Dry-run piped to apply lets a re-run update the Secret instead of failing on "already exists".
kubectl -n crossplane-system create secret generic kcp-admin-kubeconfig \
  --from-file=kubeconfig="$KUBECONFIG_FILE" --dry-run=client -o yaml | kubectl apply -f -
cat <<'YAML' | kubectl apply -f -
apiVersion: kubernetes.m.crossplane.io/v1alpha1
kind: ClusterProviderConfig
metadata:
  name: kcp
spec:
  credentials:
    source: Secret
    secretRef:
      namespace: crossplane-system
      name: kcp-admin-kubeconfig
      key: kubeconfig
YAML
