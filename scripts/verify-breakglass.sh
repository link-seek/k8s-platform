#!/usr/bin/env bash
# 验证 ops-oc break-glass 对两套集群的可用性（只读；#5 扩展版）
# 在 ops-oc 容器内执行（peer-creds 常驻；peer-admin 按需挂载）。
#
#   scripts/verify-breakglass.sh                      # 常规自检
#   EXPECT_REVOKED=1 scripts/verify-breakglass.sh     # revoke 后演练：断言 A admin 已无权限
set -uo pipefail
PEER="${PEER_KUBECONFIG:-/var/run/peer-creds/kubeconfig}"
ADMIN="${PEER_ADMIN_KUBECONFIG:-/var/run/peer-admin/kubeconfig}"
ADMIN_TALOS="${PEER_ADMIN_TALOSCONFIG:-/var/run/peer-admin/talosconfig}"
CP="${PEER_ADMIN_ENDPOINT:-192.168.1.76}"
FAIL=0
ok()   { echo "  PASS  $*"; }
bad()  { echo "  FAIL  $*"; FAIL=1; }
info() { echo "  ----  $*"; }

echo "== ops（本集群）=="
echo "  nodes=$(kubectl get nodes --no-headers 2>/dev/null | wc -l)"
echo "  talos=$(talosctl -n 192.168.1.69 get members 2>/dev/null | grep -c Member)"

echo "== A/prod deploy =="
echo "  pods=$(kubectl --kubeconfig "$PEER" get pods -A --no-headers 2>/dev/null | wc -l)"
echo "  ns=$(kubectl --kubeconfig "$PEER" get ns --no-headers 2>/dev/null | wc -l)"
echo "  gateway_edit=$(kubectl --kubeconfig "$PEER" auth can-i create deployments -n gateway 2>&1 | tail -1)"
echo "  nodes_read=$(kubectl --kubeconfig "$PEER" auth can-i get nodes 2>&1 | tail -1)"

echo "== 网关存活（port-forward，14002/14003）=="
probe() { # name, local_port
  local dep="$1" port="$2" pf pid out
  kubectl --kubeconfig "$PEER" -n gateway port-forward "deploy/$dep" "$port:$port" >/tmp/_pf.log 2>&1 &
  pid=$!
  for _ in 1 2 3 4 5; do
    sleep 1
    out="$(curl -sS --max-time 3 "http://127.0.0.1:$port/health/liveliness" 2>/dev/null | head -c 60)"
    [ -n "$out" ] && break
  done
  kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  if [ -n "$out" ]; then ok "$dep:$port → $out"; else bad "$dep:$port 无响应"; fi
}
probe opencode-go-policy 14002
probe opendesign-go-policy 14003

echo "== 规则源（R2）=="
RULES_URL="https://pub-d34014c070294990b0822c30aeca4dea.r2.dev/rules.json"
CODE="$(curl -s -o /tmp/_rules.json -w '%{http_code}' --max-time 8 "$RULES_URL" 2>/dev/null)"
if [ "$CODE" = 200 ]; then
  ok "R2 rules 200（$(wc -c </tmp/_rules.json) bytes）"
else
  bad "R2 rules 返回 ${CODE:-timeout}（先判 R2 依赖，不是网关故障）"
fi

echo "== 脱敏抽查（假密钥不回显 + 不 5xx）=="
FAKE='{"model":"no-such-model","messages":[{"role":"user","content":"HW8de0578e52820007 SK0f68b455a6384c8e"}]}'
kubectl --kubeconfig "$PEER" -n gateway port-forward deploy/opencode-go-policy 14002:14002 >/tmp/_pf.log 2>&1 &
PF=$!; sleep 2
RESP=000
for _ in 1 2; do
  RESP="$(curl -sS --max-time 15 -o /tmp/_red.out -w '%{http_code}' -H 'Content-Type: application/json' \
    --data "$FAKE" http://127.0.0.1:14002/v1/chat/completions 2>/dev/null)"
  [ "$RESP" != 000 ] && break
  sleep 2
done
kill "$PF" 2>/dev/null; wait "$PF" 2>/dev/null
case "$RESP" in
  000) bad "脱敏抽查：请求超时" ;;
  5*)  bad "脱敏抽查：网关 5xx ($RESP)" ;;
  *)   ok "脱敏抽查：HTTP $RESP（上游拒绝属预期，路径已通）" ;;
esac
grep -q 'HW8de0578e52820007' /tmp/_red.out 2>/dev/null && bad "响应回显了假密钥" || ok "响应未回显假密钥"
rm -f /tmp/_red.out /tmp/_rules.json /tmp/_pf.log

echo "== 凭据指纹 + expiry =="
for label in deploy admin; do
  kc="$PEER"; [ "$label" = admin ] && kc="$ADMIN"
  [ -f "$kc" ] || { info "$label: 未挂载，跳过"; continue; }
  cert="$(kubectl --kubeconfig "$kc" config view --raw --minify -o jsonpath='{.users[0].user.client-certificate-data}' 2>/dev/null)"
  if [ -n "$cert" ]; then
    echo "$cert" | base64 -d > /tmp/_bg.crt 2>/dev/null
    echo "  $label: $(openssl x509 -in /tmp/_bg.crt -noout -subject -enddate -fingerprint -sha256 2>/dev/null | tr '\n' ' ')"
    rm -f /tmp/_bg.crt
    continue
  fi
  tok="$(kubectl --kubeconfig "$kc" config view --raw --minify -o jsonpath='{.users[0].user.token}' 2>/dev/null)"
  if [ -n "$tok" ]; then
    echo "  $label: token-based SA $(python3 - "$tok" <<'PY'
import base64, json, sys, datetime
t = sys.argv[1].split(".")[1]
t += "=" * (-len(t) % 4)
c = json.loads(base64.urlsafe_b64decode(t))
exp = c.get("exp")
exp_s = (
    datetime.datetime.utcfromtimestamp(exp).strftime("%Y-%m-%dT%H:%M:%SZ")
    if isinstance(exp, (int, float)) else "none(static?)"
)
print(f"sub={c.get('sub','?')} exp={exp_s}")
PY
)"
    continue
  fi
  info "$label: 无 cert/token，跳过"
done

echo "== can-i 矩阵（deploy 与 admin 分开）=="
echo "  deploy:"
for verb in "get pods" "create deployments -n gateway" "get nodes" "create clusterrolebindings" "delete namespaces"; do
  printf "    %-38s %s\n" "$verb" "$(kubectl --kubeconfig "$PEER" auth can-i $verb 2>/dev/null | tail -1)"
done
if [ -f "$ADMIN" ]; then
  echo "  admin:"
  for verb in "get nodes" "create clusterrolebindings" "delete namespaces"; do
    printf "    %-38s %s\n" "$verb" "$(kubectl --kubeconfig "$ADMIN" auth can-i $verb 2>/dev/null | tail -1)"
  done
  if [ "${EXPECT_REVOKED:-0}" = 1 ]; then
    out="$(kubectl --kubeconfig "$ADMIN" auth can-i get nodes 2>&1 | tail -1)"
    echo "$out" | grep -qi '^no' && ok "revoke 演练：admin get nodes → no" || bad "revoke 后仍有权限：$out"
  fi
elif [ "${EXPECT_REVOKED:-0}" = 1 ]; then
  ok "revoke 演练：admin kubeconfig 已不存在"
else
  info "admin: 未挂载（revoke 演练需 EXPECT_REVOKED=1）"
fi

echo "== 逃生实读（auth yes != 路通）=="
if kubectl --kubeconfig "$PEER" get ns --request-timeout=10s >/dev/null 2>&1; then
  ok "deploy 实读 ns"
else
  bad "deploy 实读失败"
fi
if [ -f "$ADMIN" ]; then
  if kubectl --kubeconfig "$ADMIN" get ns --request-timeout=10s >/dev/null 2>&1; then
    ok "admin 实读 ns"
  else
    bad "admin 实读失败"
  fi
else
  info "admin 未挂载"
fi

echo "== Talos 全节点（admin 现签时）=="
if [ -f "$ADMIN_TALOS" ]; then
  MEM="$(talosctl --talosconfig "$ADMIN_TALOS" -n "$CP" etcd members 2>/dev/null | tail -n +2 | grep -c .)"
  echo "  members=$MEM"
  [ "${MEM:-0}" -ge 3 ] && ok "etcd 成员 ≥3" || bad "etcd 成员数 ${MEM:-0} < 3"
  talosctl --talosconfig "$ADMIN_TALOS" -e "$CP" -n "$CP" health --wait-timeout 2m >/dev/null 2>&1 \
    && ok "talos health" || bad "talos health 失败"
  talosctl --talosconfig "$ADMIN_TALOS" -e "$CP" -n "$CP" etcd status 2>/dev/null | head -12
else
  info "peer-admin 未挂载，Talos/etcd/节点检查跳过（预期）"
fi

echo "== 工具/存储 =="
echo "  talosctl=$(talosctl version --client 2>/dev/null | awk '/Tag/{print $2; exit}')"
df -h /root/.local/share/opencode | tail -1

echo
if [ "$FAIL" -eq 0 ]; then echo "RESULT: PASS"; else echo "RESULT: FAIL"; exit 1; fi
