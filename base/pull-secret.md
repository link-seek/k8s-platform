# 镜像拉取凭证约定

- 集群内统一使用 `swr-pull`（SWR 私有仓库凭证），由 bootstrap 时创建，**不入库**。
- 应用 Deployment 显式声明 `imagePullSecrets: [{name: swr-pull}]`，不依赖默认 SA。
