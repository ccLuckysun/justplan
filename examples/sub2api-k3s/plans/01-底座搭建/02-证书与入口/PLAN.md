# 1.2 打通 Traefik 公网入口路由与 Let's Encrypt 自动证书签发

> **上级约束**：遵循 `../PLAN.md` 与 `../../PLAN.md` 的约束与交接边界，本文件仅记录证书与入口层细节。

## 本层决策
- TLS 签发采用 cert-manager + Let's Encrypt Production ACME `DNS-01` 校验（避免暴露 80 端口给外部 HTTP-01 探测）。
- Cloudflare API Token 权限严格限定为单个 Zone（`sub2api.example.com`）的 `Zone:DNS:Edit` 与 `Zone:Zone:Read`，有效期设为 180 天。
- `/healthz` 公网探针路由要求透传轻量校验头 `X-Health-Token`，防止公网扫描器刷爆探针日志。

## 子步骤
- [!] **1.2.1** `[AI]` 下发 Traefik IngressRoute 路由规则与 `/healthz` 健康探针转发 — **验收**：集群内与公网入口携带 `X-Health-Token` 请求 `/healthz` 均返回 `200 OK`，未携带校验头返回 `403 Forbidden`
  - **记录（受阻，待复盘）**：现状：已完成 Traefik `IngressRoute` 与后端探针 Service 下发，集群内直连 Pod `/healthz` 返回 `200 OK`；障碍：公网入口经前置边缘反代转发时默认剥离了自定义请求头 `X-Health-Token`，导致公网探测被误路由并返回 `404`；下一步：确认前置反代是否允许放行 `X-Health-Token` 透传，或改为专用路径探针后决定直接修复 `1.2.1` 或重拆本步。
- [ ] **1.2.2** `[人工]` 在 Cloudflare 控制台签发单域名受限 DNS-01 API Token 并写入集群 Secret — **验收**：`kubectl get secret cloudflare-dns-token -n cert-manager` 存在且 `cert-manager` 日志无 `403/Unauthorized` 报错，Token 权限范围经截图/核对仅限 `sub2api.example.com`
- [ ] **1.2.3** `[AI→人工]` 部署 cert-manager `ClusterIssuer` 与主域名 HTTPS Ingress 并完成首签验证 — **验收**：`kubectl get certificate sub2api-tls -n sub2api` 状态为 `READY=True`，`curl -Iv https://api.sub2api.example.com/healthz` 显示正式 Let's Encrypt 证书链有效且无自签名告警
  - **交接边界**：AI 生成 `ClusterIssuer` 与主域名 HTTPS `Ingress` 清单并通过 `kubectl apply --dry-run=server` 校验后暂停；人工确认 `api.sub2api.example.com` 的 DNS `A` 记录已指向 K3s 节点公网 IP 并批准下发，随后共同核验证书进入 `READY=True`。
