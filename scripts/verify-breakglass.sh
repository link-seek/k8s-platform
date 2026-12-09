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
run 'echo "nodes=$(kubectl --kubeconfig \"$KUBECONFIG_A\" get nodes --no-headers | wc -l)"; echo "admin=$(kubectl --kubeconfig \"$KUBECONFIG_A\" auth can-i \"*\" \"*\")"; echo "talos=$(talosctl --talosconfig \"$TALOSCONFIG_A\" -n 192.168.1.76 get members 2>/dev/null | grep -c Member)"'

echo "== 工具/存储 =="
run 'echo "talosctl=$(talosctl version --client 2>/dev/null | awk "/Tag/{print \$2; exit}")"; df -h /root/.local/share/opencode | tail -1'
