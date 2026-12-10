# prod（A）切流 runbook —— 从 `talos-poc` 旧根迁到 `k8s-platform` 新根

> 铁律：改 A 的活由 ops-oc（站 B）干。动手前 verify 确认 B（fallback）全绿；A 施工期间 B 冻结。
> 本 runbook 只描述顺序与判定，不含任何密钥。每一步失败即停手回滚，不连跳。

## 0. 前置

- [ ] `k8s-platform-manifests:latest` 已发布（artifact-push 成功）
- [ ] `go-proxy-manifests:latest` 已发布，`deploy/prod` 内含双跑 Deployment
- [ ] A 上 `swr-creds`、`sops-age` 已存在
- [ ] B verify 全绿；B 进入冻结
- [ ] 人工确认：`kubectl apply -f bootstrap/prod/flux-root.yaml`（写 flux-system 单独点头）

## 1. 旧根转 prune:false（防 MirrorPrune 全量 GC）

```bash
# 在 talos-prod 仓把 clusters/poc/*.yaml 的 Kustomization 全部加 prune:false，走 PR
flux -n flux-system get ks
flux -n flux-system export ks talos-poc > /tmp/old-ks.yaml   # 留档
```

## 2. 新根 apply + 双跑

```bash
kubectl apply -f bootstrap/prod/flux-root.yaml
flux -n flux-system get ks          # prod-namespaces / prod-ingress-nginx / prod-catalog 就绪
flux -n flux-system get ks go-proxy # 应用编目就绪，双跑 Deployment Available
```

旧根保持 `suspend: true`（`flux suspend ks talos-poc ...`），争议字段新根先用 SSA Merge 过渡。

## 3. 必跑 diff

```bash
flux diff ks prod-catalog --path ./clusters/prod --recursive
```

selector / digest 变化一律走绿蓝：新 Deployment 先行，禁同名原地替换。

## 4. 网关切流（契约不变）

```bash
# 新 Deployment 已 Available 后
kubectl -n gateway get deploy,svc -o wide
# 改 Service selector 指向新 Deployment 的 label（单独 PR），验证 14002/14003 健康
kubectl -n gateway rollout status deploy/opencode-go-policy-next
```

顺序：apply 新 Deployment → wait Available → 切 Service selector（或另建新 Service 切 Ingress）→ 再删旧。
网关 KS 必须 `wait:true` + `timeout`，切断流期间 pin 住 revision。

## 5. 验收（Ready=True 不算数）

- [ ] `ReconciliationSucceeded` 且连续 ≥2 个 interval 无回退
- [ ] alerts 零 error；新旧源 revision 一致（切流窗口 pin 住）
- [ ] `flux tree ks` 新旧根逐个对 58 Deployment 做差集，39 个无归属清零
- [ ] 3 个 go-policy 消费者（xieyucheng / yingxin / cognee-trial）模型请求正常

## 6. 下线旧根

充分条件齐后：

1. 旧根 `suspend` 留 24h 冷静期
2. 改 `deletionPolicy: Orphan` 后删除
3. 复查无幽灵残留（`kubectl get deploy -A` 与 Git 清单对齐）

## 7. 归档

`clusters/poc/` 在新根 Ready 后归档；归档前一个字不动。
