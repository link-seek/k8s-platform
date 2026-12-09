# prod（待另一个智能体按 ops 同结构实施）

需要产出：

```
clusters/prod/kustomization.yaml
clusters/prod/namespaces.yaml
clusters/prod/addons/            # ingress-nginx（与 ops 的 traefik 不同，各自独立）
clusters/prod/catalog/go-proxy.yaml
clusters/prod/apps-staged/litellm-prod/
bootstrap/prod/flux-root.yaml    # 已有模板，直接 apply 前检查 secret
```

约束见 talos-ops#3 §8「迁移不变量」：Service 名 / namespace / 端口不变，先双跑再切 selector。

A = prod 已确认（talos-poc 即 prod 机器仓）。
