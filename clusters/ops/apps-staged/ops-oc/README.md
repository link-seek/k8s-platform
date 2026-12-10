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

Secret `peer-creds`（ns `ops-oc`，目标态）：
| key | 内容 |
|---|---|
| `kubeconfig` | A/prod deploy（无 Talos） |

`peer-creds` 常驻（standing），卷必需；缺失时 Pod 不启动（fail-closed）。
`peer-admin` 为按需现签（TTL，kubeconfig + talosconfig；卷可选，`grant-a-access` 写入后由 `peer-admin-gc` 回收）。
deploy 身份没有 Talos、没有 nodes（K8s 内置 view 不含集群级 nodes）；nodes/etcd 走 peer-admin。

Secret `ops-oc-gh`（ns `ops-oc`）：
| key | 内容 | 来源 |
|---|---|---|
| `GH_TOKEN` | prod 个人号 token（xieyucheng123） | `talos-ops` 的 `sync-gh-token` 从 org `PROD_GH_TOKEN` 同步；值 out-of-band，不进 Git |

Pod 侧 `GH_TOKEN` 为 optional 引用；Secret 不存在时 Pod 不失败，但 `gh` 未登录。

## 刷新方式（标准路径）
日常不手工搬钥匙：跨集群 admin 走现签（`talos-ops` 的 `grant-a-access`），带 TTL 与自动回收；用完 `revoke=true`。
只读验证用 deploy scope。admin scope 仅救援时签发，不要常驻。

常驻凭据仍可手工播种：
```bash
# 在能同时访问两套集群的维护机上执行
kubectl -n ops-oc create secret generic peer-creds \
  --from-file=kubeconfig=<A kubeconfig> \
  --from-file=talosconfig=<A talosconfig> \
  --dry-run=client -o yaml | kubectl apply -f -
```

## 验证
```bash
./scripts/verify-breakglass.sh
```
