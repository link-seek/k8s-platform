#!/usr/bin/env bash
# 验证 ops-oc break-glass 对两套集群的可用性（只读）
set -euo pipefail
NS=ops-oc
run() { kubectl -n "$NS" exec deploy/ops-oc -- sh -c "$1"; }

echo "== pod =="
kubectl -n "$NS" get deploy ops-oc

echo "== ops =="
run 'echo "nodes=$(kubectl get nodes --no-headers | wc -l)"; echo "talos=$(talosctl -n 192.168.1.69 get members 2>/dev/null | grep -c Member)"'

echo "== A/prod =="
run 'K="$PEER_KUBECONFIG"; [ -f "$K" ] || K="$KUBECONFIG_A"; T="$PEER_TALOSCONFIG"; [ -f "$T" ] || T="$TALOSCONFIG_A"; echo "cred=$([ -f "$PEER_KUBECONFIG" ] && echo peer-creds || echo ops-oc-a-creds)"; echo "nodes=$(kubectl --kubeconfig $K get nodes --no-headers | wc -l)"; echo "admin=$(kubectl --kubeconfig $K auth can-i "*" "*")"; echo "talos=$(talosctl --talosconfig $T -n 192.168.1.76 get members 2>/dev/null | grep -c Member)"'

echo "== 工具/存储 =="
run 'echo "talosctl=$(talosctl version --client 2>/dev/null | awk "/Tag/{print \$2; exit}")"; df -h /root/.local/share/opencode | tail -1'
