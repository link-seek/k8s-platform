# docker-images/k8s 四目录审计（A 集群迁移）

日期：2026-12-11　范围：#198「含 docker-images/k8s/ 四个目录 litellm/erpnext/omnara/cognee-trial」。
结论：**四个目录都不再是线上真源**。erpnext/cognee-trial 按线上 spec 重新落盘迁入；litellm/omnara 不迁，进入退役流程。

## 逐项证据

| 目录 | 仓内定义 | 线上实况 | 结论 |
|---|---|---|---|
| `litellm` | ns `litellm` / Deployment `litellm` | `gateway/litellm-prod`（镜像 `litellm-gateway@29d2b79`） | 不是同一个对象。按 #192 退役 litellm；不迁入 |
| `erpnext` | PVC `local-path` / `ReadWriteOnce` | PVC `longhorn` / `ReadWriteMany` | 已漂移。**按线上 spec 重新生成** 19 个对象迁入 |
| `omnara` | 镜像 `v0.2.27`（ns `omnara`） | 线上是 `0.2.29-k8s.6` POC 变体（talos-prod `apps/omnara`） | 旧生产 overlay，不是线上真源。不进 apps-staged，随 POC 清单收敛后归档 |
| `cognee-trial` | PVC `nfs-omnara` | PVC `lh-r-cog-data` | PVC 已漂移；Deployment/Service/ConfigMap 与线上一致，**按线上 spec 重新生成**迁入。**2026-12-15 后续**：cognee 已迁独立仓 `link-seek/cognee`（`deploy/`），PVC 为 `cognee-data-v2`（longhorn RWX），旧名 `lh-r-cog-data`/`nfs-omnara` 已不存在；本行仅作历史记录 |

## 处理原则

- 迁移清单以 `kubectl get -o json` 的**线上 spec** 为准（去掉 status/managedFields/last-applied）。
- PVC / Secret / 一次性 Job **不纳入**：数据与真值继续留在集群侧。
- `kubectl diff -k` 必须为空（或仅 generation/revision）后才允许合入；adoption 期 `prune:false` + `force:true`。
- docker-images 侧源目录暂不删除；等 prod 根 Ready、diff 清零后单独 PR 清理。

## 关联

- #198（迁出路线）、#192（litellm 去留）、#2（bootstrap）
