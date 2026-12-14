# justplan — 跨 Agent 的计划与执行 Skill 套件

`justplan` 用 5 个自包含 Markdown Skill，在项目 `plans/` 中管理立项、拆任务、执行、验收和归档，供支持 `SKILL.md` 的 Agent 使用。

## 一分钟开始：3 类文件、3 步流程

| 文件 | 用途 |
|---|---|
| `plans/PLAN.md` | 总计划，定义宏观阶段与整体验收，不标执行方 |
| `plans/01-短名/PLAN.md` | 按需展开的子计划，真正执行的叶任务标 `[AI]` 或 `[人工]` |
| `plans/PROGRESS.md` | 派生总进度，展示当前定位、待验收项与执行上下文 |

完成后可迁入 `plans/archive/<里程碑>/` 留存历史。

1. **建计划**：`用 justplan-init 为这个项目制定计划`，确认顶层草案。
2. **拆任务**：`用 justplan-phase 拆分阶段 1`，确认 AI / 人工子步骤。
3. **去执行**：`用 justplan-run 执行 1.1`，完成后标 `[?]`；回复 `验收通过 1.1` 才标 `[x]`。

需求模糊时加一次 `justplan-discuss`；外部开发或手工改代码后用 `justplan-check` 对齐。

| 符号 | 含义 | 下一步 |
|---|---|---|
| `[ ]` | 待开始 | 用 run 执行合格叶任务 |
| `[~]` | 进行中 / 暂停 | 看记录中的执行现场或待人工操作 |
| `[?]` | 已执行完成，待人工验收 | 确认通过，或指出问题打回 |
| `[x]` | 人工已验收通过 | 已闭环；实质变更需确认重开 |
| `[!]` | 受阻 / 未完成 / 验收打回 | 查看障碍，明确重试或重拆方案 |

**`[?]` 是做好了等验收；`[!]` 是仍有问题需处理。** 子步全通过后通常还需父阶段整体验收；纯容器可确认标 `[汇总]`。父级自身打回不会自动消失。

## 按意图选 Skill

| 你想做什么 | Skill | 触发示例 |
|---|---|---|
| 立项、总览、独立/历史/批量验收、顶层调整、归档、入口维护 | [justplan-init](skills/justplan-init/SKILL.md) | `/justplan-init 查看全局进度` |
| 单步需求澄清、边界拍板、就绪评估 | [justplan-discuss](skills/justplan-discuss/SKILL.md) | `/justplan-discuss 2.1` |
| 展开阶段或返工重拆 | [justplan-phase](skills/justplan-phase/SKILL.md) | `/justplan-phase 1` |
| 执行指定步骤/同父连续区间、恢复与本轮验收 | [justplan-run](skills/justplan-run/SKILL.md) | `/justplan-run 2.1-2.3` |
| 外部开发后只读取证，经确认对齐计划 | [justplan-check](skills/justplan-check/SKILL.md) | `/justplan-check 2.1` |

“进度不对”要区分：只修计划文档之间的漂移用 init；核查代码和交付物是否满足验收用 check。未展开阶段不能直接 run，简单阶段也先拆成 1–2 个真实任务。

## 安装与跨 Agent 调用

**5 个 Skill 本身是纯 Markdown，各自自包含，零运行时依赖。** [install.sh](install.sh) 是可选安装工具，需要 `python3` 和内核/文件系统独占重命名支持：macOS `renameatx_np(RENAME_EXCL)` 或 Linux `renameat2(RENAME_NOREPLACE)`。不满足时拒绝操作，不退化为普通移动；脚本兼容 macOS Bash 3.2 与 Linux。

安装器路径预设如下；请验证宿主实际加载，自然语言点名也需先发现 Skill。

| `--agent` | 安装目录 | 调用示例 |
|---|---|---|
| `agents`（默认） | `~/.agents/skills` | `用 justplan-run 执行 1.1` |
| `antigravity` | `~/.gemini/config/skills` | `/justplan-run 1.1` 或自然语言 |
| `claude` | `~/.claude/skills` | `/justplan-run 1.1` 或自然语言 |
| `codex` | `~/.codex/skills` | `$justplan-run 1.1`、`/skills` 或自然语言 |
| `cursor` | `~/.cursor/skills` | `用 justplan-run 执行 1.1` |
| `project` | 当前目录的 `.agents/skills` | 用于加载此目录的项目级宿主 |

```bash
# 在本仓库运行，按你的宿主选一条
./install.sh --agent claude
./install.sh --agent codex
./install.sh --agent cursor
./install.sh --agent antigravity

# 自定义目录：先预演，再安装
./install.sh --target /path/to/skills --dry-run
./install.sh --target /path/to/skills

# 项目本地：先进入业务项目，再调用安装器
cd /path/to/your-project
/path/to/justplan/install.sh --agent project
```

`--agent` 与 `--target` 互斥，均支持空格或 `=` 赋值；目标优先级为命令行 > `JUSTPLAN_TARGET_DIR` > `~/.agents/skills`。重复安装更新受管 Skill；`--dry-run` 只检查与预览，不创建目标目录。更多选项运行 `./install.sh --help`。

## 一个 AI → 人工 → AI 的子计划

`plans/01-报告发布/PLAN.md` 示例：草稿已验收，人工审核中，PDF 待生成。

```markdown
# 1 报告发布

> **上级约束**：见 `../PLAN.md`
> **本层决策**：报告只含公开数据。

## 子步骤

- [x] **1.1** `[AI]` 生成报告草稿 — **验收**：草稿含三张来源可查的图表
  - **验证**：三张图表与数据源逐项核对。

- [~] **1.2** `[人工]` 审核报告内容 — **验收**：审核意见已记录且无待改项
  - **依赖**：`1.1` 产出可用
  - **记录（待人工操作）**：现状：草稿就绪；障碍：待审核；下一步：确认内容。

- [ ] **1.3** `[AI]` 生成发布文件 — **验收**：PDF 可打开且图表完整
  - **依赖**：`1.2` 已验收
```

顶层宏观阶段与带指针的容器不标执行方；叶任务严格 `[AI]` 或 `[人工]`，双方接力拆开。目标 ≤ 16 字、验收 ≤ 25 字，步骤间空行，子项一句；详细命令与人工操作放对话。

## 人工操作、验收与恢复

- 人工操作结束：`1.2 已操作完成，请核验`。AI 核验到位后推进至 `[?]`，不会再次要求相同人工操作。
- 明确验收通过：`验收通过 1.2`，才标 `[x]`。
- 打回：`打回 1.2，审核意见仍有两项未处理`。记录现状、障碍与下一步，后续明确重试或重拆。
- 父级整体验收：`验收通过阶段 1`。只在满足父级待验收条件且明确确认后关闭，不能用叶步骤通过替代整体确认。

run 只闭环本轮明确枚举的已完成叶 ID，以及本轮刚进入 `[?]` 且经你明确确认的父阶段。独立、历史或跨批次批量验收交 init；同一回复里同时有“待操作”和“待验收”时，请写清对象，单个“OK”不能同时代表两种确认。

run 将范围、终点与停靠位置存入 `PROGRESS.md`，换窗口重读恢复；单步不扩至兄弟，区间须同父连续正序，已有产物先核验避免重做。`[AI]` 不是发布、生产变更、凭证变更或破坏性删除的自动授权。

## 与 /swarm 或其他执行器协作

init 可在立项或存量维护时，预览并接入项目入口受管块：默认 `AGENTS.md`，按需同步 `CLAUDE.md`、`GEMINI.md`。`CLAUDE.md` 已引用 `@AGENTS.md` 时避免重复；已有旧重复块会单独列出处理方案。块外内容保留，最终以宿主实际加载为准。

外部执行器聚焦单个 `[AI]` 叶任务；多步或人工流程用 run。简报：

```text
/swarm 请执行 plans/ 中的 [AI] 叶节点 1.2.1。
先读根计划、进度表、所属计划与全部祖先，检查目标状态和依赖。
给每个 worker 写明范围、祖先约束、验收标准，以及“禁止修改 plans/”。
独立 worktree/clone 若读不到本地 plans/，额外附目标状态与依赖核验的只读快照。
缺少计划及快照就停止；完成后返回产物、证据与未完成项。
```

简报要求适用于共享与独立工作区。外部执行器及子 Agent 只读计划；完成后用 `/justplan-check 1.2.1` 出证据表，经确认对齐 `[?]`，再按 ID 验收。check 不补代码、不跑有副作用的构建；无法只读核实的项保持原状。

## Git 隔离、维护与退出

init 可在当前工作区 `.gitignore` 加受管 `/plans/` 条目，仅忽略该根目录计划，不影响 `src/plans/`。也可选 Git 解析出的本地 `info/exclude`，子项目按仓库相对路径锚定并保留其他项目条目。写后检查忽略来源及追踪清单，明确报告是否真正生效。

忽略规则不会取消已追踪文件。需要 `git rm -r --cached -- plans/` 时会先列清单并请求明确确认，失败不自动加 `-f`。取消追踪只作用于当前分支索引；切至仍追踪计划的旧分支时，`git checkout` 默认可能覆盖本地被忽略的同名文件，先检查目标树并备份。各分支均未追踪时，同一工作目录的计划会跨分支沿用，不会自动按分支隔离。

计划写入、父级汇总、编号与冲突处理的精确定义见各 Skill 内嵌的“共享核心协议”。同项目保持一个计划写入窗口；`PLAN.md` 是事实来源，`PROGRESS.md` 可重建。ID 永不复用，废弃目录留存但不纳入活动进度。全部顶层阶段验收后，可确认归档当前计划、活跃及本轮废弃子树，核验链接后结束；新里程碑需要另行立项，永久清理还需二次确认。

```bash
# 先预览卸载；与安装时选择相同目标
./install.sh --agent codex --uninstall --dry-run
./install.sh --agent codex --uninstall
```

**默认卸载跳过未托管同名路径并警告，继续移除受管 Skill。** 没有受管项时报告移除 0 项并成功退出；结果同时报告跳过数量。`--force` 安装会覆盖未托管同名路径，卸载会删除它们，使用前检查内容。5 个白名单以外的兄弟目录不受影响。

安装器使用受管标记、协作锁、锁内独占重命名探针与磁盘状态回滚；失败保留无法恢复的非空备份/回收目录。锁只约束本安装器。

卸载只移除 Skill，不等于退出项目配置。退出可先用 init 移除本项目入口/忽略块，不删整文件；共享 `info/exclude` 保留其他项目条目，无块不操作。计划保留或归档单独决定。

## 仓库结构

```text
justplan/
├── .gitignore
├── README.md
├── install.sh
└── skills/
    ├── justplan-init/SKILL.md
    ├── justplan-discuss/SKILL.md
    ├── justplan-phase/SKILL.md
    ├── justplan-run/SKILL.md
    └── justplan-check/SKILL.md
```
