# prod（A 集群）平台层

结构（Flux 依赖链，逐级 `dependsOn` + `wait:true`）：

```
clusters/prod/
  kustomization.yaml              # 根：只放 flux/ 三个子 Kustomization
  namespaces/namespaces.yaml      # gateway（privileged）等共享 ns
  addons/ingress-nginx/           # A 用 ingress-nginx（与 ops 的 traefik 各自独立）
  catalog/go-proxy.yaml           # 应用编目：path 指向 go-proxy 仓 ./prod
  flux/
    namespaces.yaml               # prod-namespaces
    addons-ingress-nginx.yaml     # prod-ingress-nginx ← dependsOn prod-namespaces
    catalog.yaml                  # prod-catalog        ← dependsOn prod-ingress-nginx
```

约束（talos-ops#3 §8）：

- Service 名 `opencode-go-policy` / `opendesign-go-policy`、namespace `gateway`、端口 14002/14003 不变。
- 先双跑（临时 Deployment 名）再切 Service selector；同名原地替换禁止。
- `apps-staged/<app>/` 上限 10 个目录，超限先建应用仓再迁。
- 切流步骤见 `docs/runbooks/prod-cutover.md`；bootstrap apply 写 flux-system，必须人工单独确认。
