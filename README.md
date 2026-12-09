# k8s-platform

平台 + 编目层：**Flux 根、集群 addon、应用 catalog、出口拓扑**。
两个集群（`ops` / `prod`）共用本仓，集群维度是一级目录。

## 边界（硬规则）

- 本仓 **不放** Deployment / Service / env / 镜像 digest —— 那些属于各应用仓。
- `catalog/` 只回答"去哪里拉、装到哪个 path"。
- `apps-staged/` 是未抽取应用的暂存区，上限 10 个目录，有代码仓就必须迁出。

## 目录

| 路径 | 作用 |
|---|---|
| `base/` | 共享参考：默认 netpol、quota 模板、出口拓扑、pull-secret 约定（**未被任何 Kustomization 引用**） |
| `bootstrap/<cluster>/flux-root.yaml` | 手工 apply 一次的 Flux 根（不进 artifact 的 reconcile 路径） |
| `clusters/<cluster>/` | 该集群的 addon、catalog、apps-staged |
| `.github/workflows/artifact-push.yml` | push main → `flux push artifact` → SWR |

## 交付

```
push main → CI: flux push artifact oci://swr.../k8s-platform-manifests:latest
每个集群的 OCIRepository 轮询 latest → Kustomization(path: ./clusters/<cluster>) 对账
```

## 引导（每集群一次）

```bash
kubectl apply -f bootstrap/ops/flux-root.yaml
```

前置：`swr-creds`、`sops-age` 两个 Secret 已在 `flux-system`。

Refs: link-seek/talos-ops#3
