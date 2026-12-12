# k3s 救生艇清单（冻结归档，非活跃部署）

来源：`link-seek/infra` 仓 `clusters/k3s/`（infra 已归档，2026-12-07）。
搬入时间：2026-12-11（talos-prod#103 用户决策：可以搬）。

## 现状（实测）

- `.69` 现在是 **Talos B 集群的 CP**（`talos-ops-cp-01`），不是 k3s 节点
- B 集群里没有任何 k3s 工作负载（已全量 Talos 化）
- `opencode-ops.xieyucheng.top` 无 DNS 解析（救生艇域名从未正式上线）
- 本目录清单**不再被任何 Flux 引用**，仅作救生艇设计的历史存档

## 恢复条件（如需重建救生艇）

1. 单独一台机器装 k3s（不能是 .69 Talos CP）
2. 只跑：Traefik + 救生艇 opencode + home-oc-backend + egress（#103 原设计）
3. 清单以本目录为蓝本，但需逐个核对（litellm/kyverno/erpnext 等条目已过时）

## 历史背景

home-oc 证书链路在 k3s Traefik 上、Talos 侧证书装错地方（#103 背景）。
后续 A/B 双 Talos 已替代该设计，救生艇域名的故障排查不再适用。
