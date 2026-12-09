# 出口拓扑（单一真源）

## 当前事实

| 物理节点 | 地址 | 角色 | 服务的集群 |
|---|---|---|---|
| `talos-ops-edge-01`（OCI `vm-proxy`） | `10.0.0.3` / `155.248.188.63` | egress（hostNetwork） | **ops 与 prod 共用** |
| tailnet `mesh-oci-proxy` | `100.73.221.121` | 同源设备 | prod（A）旧 litellm 出口；先不删 |

来源：talos-poc#192 只读盘点。A = prod 已确认。

## 影响

1. 该节点归属 `talos-ops`（它是 ops 的 edge），但 **prod 的出口依赖它**。
2. 重建/升级该节点会**同时**影响 ops 与 prod 的模型出口 → `talos-ops` 的重建 runbook 必须写明。
3. `hostNetwork` + `nodeSelector: talos-ops-edge-01` 是**出口绑定**，不是调度偏好，不要当资源配置调。
4. ops / prod 的 ingress 各自独立（ops=traefik，prod=ingress-nginx），但出口节点当前共用——这是两回事，不要混在一起改。

## 待补

- prod 自有 egress 的方案（talos-poc#192 方案 A/B）确定后，在此表追加一行并标注切换日期。
