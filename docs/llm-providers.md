# LLM 提供商与模型（2026-12-24 起）

统一口径见 [k8s-platform#163](https://github.com/link-seek/k8s-platform/issues/163)。本页是对照表与不变量。

## 单一真源

Chat/agent 只认一个 org 变量：

```json
OPENCODE_MODEL = {
  "cli": "corouter/deepseek-v4.1-flash-eco",
  "apiBase": "https://amr-link.open-design.ai/v1"
}
```

key 统一用 `secrets.OPENDESIGN_KEY`（与已删除的 `COROUTER_API_KEY` 同值）。

## 对照表

| 用途 | 模型 | 端点 | key | 变量 |
|---|---|---|---|---|
| chat / agent | `deepseek-v4.1-flash-eco` | `https://amr-link.open-design.ai/v1` | `OPENDESIGN_KEY` | `OPENCODE_MODEL`（org） |
| JEV（intake） | `jev-1.13-free` | `https://opencode.ai/inference/systemone/v1/systemone` | `OPENCODE_API_KEY` | `JEV_MODEL`（org） |
| embedding | `@cf/baai/bge-m3` | Cloudflare Workers AI | Cloudflare token | `EMBEDDING_MODEL`（org） |
| team 镜像（**唯一例外**） | `huawei-maas/deepseek-v4.1-flash-1017` | 华为 MAAS | 镜像内 | `docker/opencode-team/opencode.jsonc` |

## 不变量

1. **chat 单模型、无 fallback**：`OPENCODE_MODEL` 不写 `fallback_cli`；429/错误直接失败，不做模型降级。
2. **改模型只改 `OPENCODE_MODEL`**：workflow 不再读 repo 级 `AGENT_MODEL`；talos-prod 从该 JSON 解析 `apiId`。
3. **禁止再用 `opencode-go/*`**：OpenCode Go 订阅已于 2026-12-18 到期，相关 key/模型均已失效。
4. **JEV 失败是 fail-open**：`intake` 在 JEV 调用失败时把语义分类置 `unknown`，不阻塞 issue；这不是模型回落。
5. **team 是明确保留的例外**：team 镜像只用华为 MAAS，不跟随 eco；改动需单独评估。

## 验证探针

- `opencode-github-bot` 仓：`chat-probe`（chat）、`jev-probe`（JEV）
- 两个探针均只读、手动 dispatch；失败即 fail-closed 报错。
