#!/usr/bin/env bash
# Runs kcp as one process on the lab VM: an API server with workspaces, no nodes, no pods.
# Data lives in ~/kcp-data. Safe to re-run: a running kcp is left alone.
# After a VM restart, run connect-crossplane.sh next: kcp issues new admin credentials.
# Usage: platform/kcp/start-kcp.sh
set -euo pipefail

readonly KCP_VERSION=0.34.1
readonly DATA_DIR="$HOME/kcp-data"
readonly KUBECONFIG_FILE="$DATA_DIR/admin.kubeconfig"
readonly WAIT_SECONDS=180

die() { echo "error: $*" >&2; exit 1; }

if ! command -v kcp >/dev/null; then
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) die "unsupported CPU architecture: $(uname -m)" ;;
  esac
  tarball=$(mktemp)
  trap 'rm -f "$tarball"' EXIT
  curl -fsSLo "$tarball" "https://github.com/kcp-dev/kcp/releases/download/v${KCP_VERSION}/kcp_${KCP_VERSION}_linux_${arch}.tar.gz"
  # /usr/local is root's, so the extract needs sudo.
  sudo tar xzf "$tarball" -C /usr/local bin/kcp
fi

mkdir -p "$DATA_DIR"
if ! pgrep -x kcp >/dev/null; then
  # Without < /dev/null, kcp holds the terminal's input and this script never returns.
  nohup kcp start --root-directory "$DATA_DIR" > "$DATA_DIR/kcp.log" 2>&1 < /dev/null &
fi

# Wait for the kubeconfig to appear and the API to answer, but not forever.
deadline=$(( $(date +%s) + WAIT_SECONDS ))
until [ -f "$KUBECONFIG_FILE" ] && KUBECONFIG="$KUBECONFIG_FILE" kubectl get --raw /readyz >/dev/null 2>&1; do
  [ "$(date +%s)" -lt "$deadline" ] || die "kcp not ready after ${WAIT_SECONDS}s; see $DATA_DIR/kcp.log"
  sleep 2
done
echo "kcp is ready. Server: $(KUBECONFIG="$KUBECONFIG_FILE" kubectl config view -o jsonpath='{.clusters[0].cluster.server}')"
