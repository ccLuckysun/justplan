# 2. 部署 Sub2API 数据依赖与核心业务服务

> **上级约束**：遵循 `../PLAN.md` 中的全局约束与步骤 `2` 交接边界，本文件仅记录业务与数据层决策及子步进度。

## 本层决策
- 数据层采用集群内单副本 PostgreSQL 16（20Gi `local-path-retained` PVC）与单副本 Redis 7（4Gi AOF 持久化 PVC），仅开放 `ClusterIP` 供 `sub2api` 命名空间内访问。
- Sub2API 业务 Deployment 默认运行 2 副本，配置 `requests: 250m/512Mi`、`limits: 1000m/1Gi` 及滚动更新策略 `maxUnavailable: 0`。
- 所有敏感凭据统一使用 `sops` 加密存储于宿主机 `/etc/sub2api/secrets.enc.env`（严禁落盘明文文件），通过 `sops -d` 管道注入集群创建 Kubernetes `Secret`（`sub2api-db-secret` 与 `sub2api-redis-secret`）。

## 子步骤
- [x] **2.1** `[AI]` 校验并锁定 Sub2API 生产镜像版本与非 root 运行规范 — **验收**：`k8s/app/kustomization.yaml` 已锁定镜像精确版本与 SHA256 摘要，容器本地干跑核验默认 UID 为 `1000` 且二进制启动参数校验通过
  - **验证**：已验收 — 已锁定 `ghcr.io/sub2api/sub2api:v1.4.2@sha256:9f3c...a81e`，非 root UID `1000` 与健康检查子命令均实测通过。
- [~] **2.2** `[AI→人工]` 交付 PostgreSQL 与 Redis 持久化清单并完成生产密钥注入与拉起 — **验收**：`sub2api-db-secret` 与 `sub2api-redis-secret` 已创建，`postgres-0` 与 `redis-0` 处于 `Running (1/1)` 且挂载卷为 `local-path-retained`，宿主机无明文密钥文件残留
  - **交接边界**：AI 输出 StatefulSet、PVC 与 Secret 样例模板并通过客户端校验后暂停；人工使用 `sops` 编辑宿主机加密文件 `/etc/sub2api/secrets.enc.env` 并通过管道创建 `sub2api-db-secret` 与 `sub2api-redis-secret`（不落盘明文），完成后通知 AI 核实 Secret 就绪并推进数据层 Pod 拉起验证。
  - **记录（待人工操作）**：现状：AI 已交付 `k8s/data/postgres.yaml`、`k8s/data/redis.yaml` 与 `k8s/data/secrets.example.yaml` 并通过 `kubectl apply --dry-run=client` 校验；障碍：等待人工通过 `sops` 加密文件 `/etc/sub2api/secrets.enc.env` 管道注入生产口令并创建集群 `sub2api-db-secret` 与 `sub2api-redis-secret`；下一步：人工完成加密注入并确认无明文残留后回报，由 AI 核对 Secret 字段完整性并启动数据层 Pod 健康检查。
- [?] **2.3** `[AI]` 编排 Sub2API Deployment、ConfigMap 与探针模板并通过服务端干跑校验 — **验收**：`kubectl apply -k k8s/app/ --dry-run=server` 退出码为 `0`，清单包含 2 副本配置、`readinessProbe`/`livenessProbe` 及资源上下限且无明文密钥
  - **验收提示**：`k8s/app/deployment.yaml` 与 `k8s/app/configmap.yaml` 已通过服务端干跑校验，请审阅资源配额、副本数与探针超时参数后确认验收。
- [ ] **2.4** `[AI]` 拉起 Sub2API 业务服务并执行数据库迁移校验与 `/v1/models` 端到端冒烟 — **验收**：数据库迁移 Job 状态 `Complete`，2 个 Sub2API Pod 全部 `Running (1/1)`，持测试 Key 请求 `/v1/models` 返回 `200 OK` 且响应体包含预期上游模型列表
