# 1.2 打通公网入口与 Let's Encrypt 证书

> **上级约束**：见 `../PLAN.md` 与 `../../PLAN.md`
> **本层决策**：cert-manager 走 `DNS-01` 签发（不暴露 80 端口）；Cloudflare Token 仅限单域名 180 天；`/healthz` 校验 `X-Health-Token`。

## 子步骤

- [!] **1.2.1** `[AI]` 配置 Traefik 路由与健康探针转发 — **验收**：携带校验头访问 `/healthz` 返回 `200`，无头返回 `403`
  - **记录（受阻，待复盘）**：现状：集群内探针通 `200`；障碍：前置反代剥离了 `X-Health-Token` 致公网 `404`；下一步：确认反代放行头或改专用路径后修复/重拆

- [ ] **1.2.2** `[人工]` 签发 Cloudflare DNS-01 Token 并写入集群 — **验收**：`cloudflare-dns-token` Secret 存在且无 `403` 鉴权报错
  - **操作要点**：在 Cloudflare 控制台生成单域名读写权限 Token 并创建集群 Secret

- [ ] **1.2.3** `[AI]` 部署证书签发器并过服务端干跑 — **验收**：`ClusterIssuer` 与 HTTPS `Ingress` 清单干跑退出码 `0`

- [ ] **1.2.4** `[人工]` 确认公网 DNS 生效并下发证书验证 — **验收**：证书状态 `READY=True`，公网 HTTPS 链有效无告警
  - **操作要点**：核对 `A` 记录指向节点公网 IP 后批准下发，确认证书签发成功
