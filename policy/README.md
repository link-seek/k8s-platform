# k8s-platform — policy

L1 平台策略的单一真源。应用层仓库不复制策略，只被策略约束。

| 路径 | 用途 |
|---|---|
| `base/policy/kyverno.yaml` | 6 条 Kyverno CEL ValidatingPolicy（运行时 admission） |
| `policy/kyverno/test-good.yaml` | 合规样本，必须全 pass |
| `policy/kyverno/test-bad.yaml` | 违规样本，必须被拒 |
| `scripts/omnara_cross_cluster_validate.py` | Omnara 跨集群验证矩阵（与 breakglass 验证并列） |

CI：`.github/workflows/policy-check.yml` 在 PR 阶段用 kyverno CLI 跑同一份策略（shift-left）。

## 迁移说明

- 源文件 `talos-prod/apps/kyverno-policy.yaml`、`talos-prod/policy/kyverno/*`、
  `talos-prod/scripts/omnara_cross_cluster_validate.py` 在 k8s-platform#9 迁入本仓。
- 源文件删除走单独 PR（talos-prod 侧），由人工合；在删除前两边内容必须逐字一致。
- 策略改造（PolicyException / background / clusteradmin binding）按 k8s-platform#4 顺序做，
  **Audit 先行，Deny 后置**。
