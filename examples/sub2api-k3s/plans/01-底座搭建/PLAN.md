# 1. 搭建单节点 K3s 底座、隔离存储与公网 HTTPS 入口

> **上级约束**：遵循 `../PLAN.md` 中的全局约束与步骤 `1` 交接边界，本文件仅记录本层新增决策与子步状态。

## 本层决策
- 保留 K3s 内置 Traefik 作为唯一入口控制器，不额外部署第二套 Nginx Ingress。
- 数据持久化基于 `local-path` 派生独立 `local-path-retained` StorageClass（`ReclaimPolicy: Retain`），防止误删 PVC 导致数据库卷回收。
- `sub2api` 命名空间默认启用入站拒绝 `NetworkPolicy`，仅显式放行来自 `kube-system`（Traefik）的业务端口与同命名空间内部通信。

## 子步骤
- [x] **1.1** `[AI]` 初始化单节点 K3s 集群并创建 `sub2api` 命名空间与最小权限 RBAC — **验收**：`kubectl get nodes` 输出节点状态 `Ready` 且版本为 `v1.31.x`，`kubectl auth can-i --list -n sub2api --as=system:serviceaccount:sub2api:sub2api-app` 仅包含只读 ConfigMap/Secret 权限
  - **验证**：已验收 — 单节点 `v1.31.4+k3s1` 就绪，`sub2api` 命名空间与只读 `ServiceAccount` 权限实测匹配预期。
- [!] **1.2** `[AI→人工]` 打通 Traefik 公网入口路由与 Let's Encrypt 自动证书签发 — **验收**：外部网络访问 `https://api.sub2api.example.com/healthz` 返回 `200 OK`，TLS 证书由 Let's Encrypt 正式签发且剩余有效期超过 60 天 → `./02-证书与入口/PLAN.md`
  - **交接边界**：AI 负责 Traefik 路由、健康探针转发及 cert-manager 声明式清单；人工负责 Cloudflare 控制台签发受限 DNS-01 Token 与公网 DNS 解析切换。
  - **记录（受阻）**：派生自 `1.2.1` 受阻，详情见子计划。
- [?] **1.3** `[AI]` 创建持久化存储类 `local-path-retained` 与默认入站拒绝网络策略 — **验收**：`kubectl get sc local-path-retained -o jsonpath='{.reclaimPolicy}'` 输出 `Retain`，未授权测试 Pod 访问 `sub2api` 内目标端口超时被拒而 Traefik 命名空间转发放行
  - **验收提示**：`k8s/base/storageclass.yaml` 与 `k8s/base/networkpolicy.yaml` 已下发并完成跨命名空间阻断实测，请核对 `kubectl get sc,netpol -n sub2api` 后确认验收。
