#!/usr/bin/env bash
# KubeVirt in software-emulation mode: the lab has no /dev/kvm (no nested virtualization),
# so QEMU emulates the CPU (TCG). Correct, but much slower than real hardware virtualization.
# Usage: platform/kubevirt/install.sh
set -euo pipefail

readonly VERSION=v1.10.0
readonly BASE_URL="https://github.com/kubevirt/kubevirt/releases/download/$VERSION"

die() { echo "error: $*" >&2; exit 1; }
case "$(uname -m)" in
  x86_64) arch=amd64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *) die "unsupported CPU architecture: $(uname -m)" ;;
esac

# The operator manifest has a CRD too big for client-side apply's annotation, so use server-side apply.
kubectl apply --server-side -f "$BASE_URL/kubevirt-operator.yaml"
kubectl -n kubevirt rollout status deploy/virt-operator --timeout=300s
kubectl apply --server-side -f "$BASE_URL/kubevirt-cr.yaml"
kubectl -n kubevirt patch kubevirt kubevirt --type=merge \
  -p '{"spec":{"configuration":{"developerConfiguration":{"useEmulation":true}}}}'
kubectl -n kubevirt wait kv kubevirt --for condition=Available --timeout=900s

# /usr/local/bin is root's: download to a temporary file, then install it with sudo.
virtctl_tmp=$(mktemp)
trap 'rm -f "$virtctl_tmp"' EXIT
curl -fsSLo "$virtctl_tmp" "$BASE_URL/virtctl-$VERSION-linux-$arch"
sudo install -m 0755 "$virtctl_tmp" /usr/local/bin/virtctl
virtctl version --client
echo KUBEVIRT_READY
