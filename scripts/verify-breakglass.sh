#!/usr/bin/env bash
# 验证 ops-oc break-glass 对两套集群的可用性（只读）
# peer-creds = A deploy（只有 kubeconfig，无 Talos；nodes 属 view 盲区，预期 no）
# peer-admin = A 现签 admin（kubeconfig + talosconfig，按需挂载）
set -euo pipefail
NS=ops-oc
run() { kubectl -n "$NS" exec deploy/ops-oc -- sh -c "$1"; }

echo "== pod =="
kubectl -n "$NS" get deploy ops-oc

echo "== ops =="
run 'echo "nodes=$(kubectl get nodes --no-headers | wc -l)"; echo "talos=$(talosctl -n 192.168.1.69 get members 2>/dev/null | grep -c Member)"'

echo "== A/prod deploy =="
run 'echo "pods=$(kubectl --kubeconfig $PEER_KUBECONFIG get pods -A --no-headers 2>/dev/null | wc -l)"; echo "ns=$(kubectl --kubeconfig $PEER_KUBECONFIG get ns --no-headers 2>/dev/null | wc -l)"; echo "gateway_edit=$(kubectl --kubeconfig $PEER_KUBECONFIG auth can-i create deployments -n gateway 2>&1)"; echo "nodes_read=$(kubectl --kubeconfig $PEER_KUBECONFIG auth can-i get nodes 2>&1 | tail -1)"'

echo "== A/prod 现签 admin =="
run 'if [ -f "$PEER_ADMIN_KUBECONFIG" ]; then echo "present=yes"; echo "admin_nodes=$(kubectl --kubeconfig $PEER_ADMIN_KUBECONFIG get nodes --no-headers 2>/dev/null | wc -l)"; echo "admin_can=$(kubectl --kubeconfig $PEER_ADMIN_KUBECONFIG auth can-i "*" "*" 2>/dev/null)"; echo "admin_talos=$(talosctl --talosconfig $PEER_ADMIN_TALOSCONFIG -n 192.168.1.76 get members 2>/dev/null | grep -c Member)"; else echo "present=no"; fi'

echo "== 工具/存储 =="
run 'echo "talosctl=$(talosctl version --client 2>/dev/null | awk "/Tag/{print \$2; exit}")"; df -h /root/.local/share/opencode | tail -1'
