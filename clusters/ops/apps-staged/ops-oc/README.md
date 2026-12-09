# ops-oc break-glass

## 权限模型
- 常备全量权限：SA `ops-oc-breakglass` → `cluster-admin`
- 认证：`OPENCODE_SERVER_PASSWORD`（当前为简单密码，后续再改造）
- 入口：NodePort 30497 / `https://ops-oc.xieyucheng.top`

## 凭证（不进 Git，out-of-band 引导）
Secret `ops-oc-breakglass`（ns `ops-oc`）：
| key | 内容 |
|---|---|
| `kubeconfig` | ops 集群 admin |
| `talosconfig` | ops 集群 admin |
| `litellm-api-key` | 模型网关 key |

Secret `ops-oc-a-creds`（ns `ops-oc`）：
| key | 内容 |
|---|---|
| `kubeconfig` | A/prod admin |
| `talosconfig` | A/prod admin |

## 刷新方式（标准路径）
从仓 secret 读取并写入，不经过 gist：
```bash
# 在能同时访问两套集群的维护机上执行
kubectl -n ops-oc create secret generic ops-oc-a-creds \
  --from-file=kubeconfig=<A kubeconfig> \
  --from-file=talosconfig=<A talosconfig> \
  --dry-run=client -o yaml | kubectl apply -f -
```

## 验证
```bash
./scripts/verify-breakglass.sh
```
