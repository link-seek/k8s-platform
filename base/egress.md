# 出口拓扑（单一真源）

## 当前事实（2026-12-11 起）

| 集群 | 出口 | 地址 | 说明 |
|---|---|---|---|
| prod（A） | **自有**：各节点直接出网（云 NAT / 公网 IP），无代理 | — | 模型流量由集群内 `go-proxy`（`gateway/opencode-go-policy`）直连上游 |
| ops（B） | `talos-ops-edge-01`（OCI `vm-proxy`） | `10.0.0.3` / `155.248.188.63` | **只服务 ops**；hostNetwork 出口绑定 |

## 变更记录

| 日期 | 变更 | 依据 |
|---|---|---|
| 2026-12-11 | A 不再依赖 B edge 出口 | litellm 退役（`gateway/litellm-prod` 已删）；全集群无 `HTTP(S)_PROXY` 消费者；`litellm.linkseek.net.cn` 改为 A 内 `opencode-go-policy:14002` |
| 2026-12-11 | tailnet `mesh-oci-proxy`（`100.73.221.121`）已删除 | 离线 4 天、无消费者；`tailnet-device-gc` 流水线执行（talos-ops#19） |

## 影响与不变量

1. **A 与 B 的出口已解耦**：重建 `talos-ops-edge-01` 只影响 ops，不再影响 prod。
2. `hostNetwork` + `nodeSelector` 是**出口绑定**，不是调度偏好；改动前先看本节。
3. ops / prod 的 ingress 各自独立（ops=traefik，prod=ingress-nginx + ingress-ali），与出口是两件事。

## 未来：A 需要固定出口 IP 时

当前无需求。若出现（例如上游要求 IP 白名单），按以下顺序选：

1. **A 自有节点 hostNetwork 代理**：`talos-dxp-hrb`（arm64，5.3Gi 空闲）或 `talos-edk-lpt`，固定公网 IP，只服务 A。
2. **独立最小 OCI 实例**：与计算节点解耦，重建互不影响（多一台机器成本）。
3. 不要回退到"共用 B edge"——已明确否决（#8）。

来源：talos-poc#192 只读盘点、k8s-platform#8、talos-prod#192（已关闭）。
