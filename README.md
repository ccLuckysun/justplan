# `justplan` — 跨 Agent 通用的计划与执行 Skill 套件

`justplan` 是一套**跨 Agent 通用的纯 Markdown 计划与执行套件**（兼容 Claude Code、Codex CLI、Cursor、Antigravity、Gemini CLI 等任何支持开放 `SKILL.md` 规范的 Agent），把项目从立项、拆任务、执行到人工验收全流程落进项目目录的 `plans/` 中。

---

## 一、1 分钟看懂核心架构

你只需要记住 **3 个文件、1 条主路径、5 个状态**：

1. **4 句话看懂文件分工**：
   - `plans/PLAN.md`：**总计划**，只定宏观阶段方向与验收标准（不标 `[AI]`/`[人工]`）。
   - `plans/01-xxx/PLAN.md`：**子计划**（按需展开），放真正可执行的任务，每步明确标 **`[AI]`** 或 **`[人工]`**。
   - `plans/PROGRESS.md`：**总进度表**，由 AI 自动汇总维护，看一眼就知道全局进度、当前卡点与执行范围。
   - `plans/archive/<里程碑>/`：**历史归档**，一轮全部验收 `[x]` 后整棵迁入，保持当前目录清爽。

2. **最短日常工作流（正常只需 3 步）**：
   - **建计划**：`用 justplan-init 为这个项目制定计划` → 确认顶层方向草案
   - **拆任务**：`用 justplan-phase 拆分阶段 1` → 确认 `[AI]` / `[人工]` 子步骤清单
   - **去执行**：`用 justplan-run 执行 1.1` → AI 完成标 `[?]`，你回复 `验收通过 1.1` 才标 `[x]`
   > 仅当某步需求模糊时才用 `justplan-discuss`；仅当外部开发或手动改代码后才用 `justplan-check` 核对对齐。

3. **5 个状态符号一眼看懂（看符号就知道成没成、轮到谁）**：
   | 符号 | 含义 | 代表什么 | 轮到谁 / 你该怎么处理 |
   |---|---|---|---|
   | `[ ]` | **待开始** | 还没动工 | 可用 `justplan-run` 开始执行 |
   | `[~]` | **进行中 / 暂停** | 正在做，或人工步骤暂停等待中 | AI 执行中，或看下方 `记录` 由你完成 `[人工]` 操作 |
   | `[?]` | **待人工确认（等你验收）** | **不是失败**——AI 已自检完成，或子步骤已全通过 | **等你确认**：满意回复 `验收通过 <ID>`（变 `[x]`）；不满意打回（变 `[!]`） |
   | `[x]` | **已验收通过（彻底完成）** | 你已明确验收通过的最终完成态 | 已闭环，无需再动 |
   | `[!]` | **失败 / 受阻 / 验收打回** | 执行报错、外部卡住，或被你打回 | 看该步下方 `记录` 的障碍原因，指示 AI 重试或用 `justplan-phase` 重拆 |

   > **记住最关键的两个**：**`[?]` = 做好了，等你确认验收**；**`[!]` = 失败/卡住/被打回，需要处理**。

---

## 二、按你的意图选 Skill（不用死背名字）

| 你想干嘛 | 对应 Skill | 一句话触发示例 |
|---|---|---|
| 立项建总计划、看总进度、批量验收/打回、里程碑归档 | `justplan-init` | `用 justplan-init 为这个项目制定计划` / `验收通过 1.3` |
| 某一步需求还不清、边界没拍板（按需） | `justplan-discuss` | `用 justplan-discuss 讨论一下 2.1` |
| 把某个宏观阶段拆成可执行的 `[AI]` / `[人工]` 子步，或返工重拆 | `justplan-phase` | `用 justplan-phase 拆分阶段 1` |
| 精准执行指定步骤/区间（绝不越界偷跑） | `justplan-run` | `用 justplan-run 执行 1.1` / `用 justplan-run 执行 2.1-2.3` |
| 外部开发或手工改完代码后，只读核对进度并对齐文档（按需） | `justplan-check` | `用 justplan-check 核对当前代码进度` |

```mermaid
flowchart LR
    P["justplan-init<br/>立项 · 总览 · 验收 · 归档"] --> PH["justplan-phase<br/>拆成 AI / 人工 子步骤"]
    PH --> R["justplan-run<br/>冻结范围 · 逐步执行 · 停靠验收"]
    PH -. "需求不清时" .-> D["justplan-discuss<br/>补盲 · 5项就绪拍板"] --> PH
    R --> P
    EXT["外部开发 / 手工改代码"] -.-> C["justplan-check<br/>只读取证 · 对齐进度"] --> P
```

---

## 三、安装与跨 Agent 调用方式

使用仓库根目录的 `./install.sh` 一键安装（纯 Markdown 单文件自包含，零外部脚本依赖）。

### 1. 支持的 Agent 与发现路径

| `--agent` 预设 | 安装目标目录 | 适用 Agent | 日常调用语法示例 |
|---|---|---|---|
| `antigravity` | `~/.gemini/config/skills` | Antigravity | `/justplan-run 1.1` 或自然语言 |
| `claude` | `~/.claude/skills` | Claude Code | `/justplan-run 1.1` 或自然语言 |
| `codex` | `~/.codex/skills` | Codex CLI | `$justplan-run 1.1`、`/skills` 或自然语言 |
| `cursor` | `~/.cursor/skills` | Cursor | `用 justplan-run 执行 1.1` |
| `agents`（默认） | `~/.agents/skills` | 通用全局（OpenCode / 支持 `~/.agents/skills` 的 Agent） | `用 justplan-run 执行 1.1` |
| `project` | `<当前目录>/.agents/skills` | 项目级团队共享（如 Codex / 支持 `.agents/skills` 的宿主） | `用 justplan-run 执行 1.1` |

> **提示**：不同 Agent 的官方 Skill 发现目录与斜杠前缀各不相同（如 Claude Code 默认读取 `~/.claude/skills` 与项目 `.claude/skills`，Antigravity 读取 `~/.gemini/config/skills`，Codex 读取 `.agents/skills` 与 `~/.codex/skills`）。请根据你使用的工具选择对应 `--agent` 预设；**自然语言直接点名（如 `用 justplan-run 执行 1.1`）在所有 Agent 中通用**。

### 2. 常用安装命令

```bash
# 安装到指定 Agent（推荐直接指定你用的工具）
./install.sh --agent antigravity
./install.sh --agent claude
./install.sh --agent codex
./install.sh --agent cursor

# 安装到业务项目本地（先进入你的业务项目根目录，再用本仓库的绝对路径运行）
cd /path/to/your-project
/Users/cc/Desktop/justplan/install.sh --agent project

# 自定义目标目录或环境变量（与 --agent 互斥）
./install.sh --target /tmp/test-skills
JUSTPLAN_TARGET_DIR=/tmp/test-skills ./install.sh

# 预演检查 / 卸载（仅移除 5 个受管目录，绝不触碰其他 Skill）
./install.sh --agent antigravity --dry-run
./install.sh uninstall --agent antigravity
```

---

## 四、计划怎么写才清爽（规则与示例）

### 1. 四条核心写作铁律
- **主计划不标执行方**：顶层 `plans/PLAN.md` 与带 `→ ./.../PLAN.md` 指针的容器节点**不标 `[AI]`/`[人工]`**，只定阶段方向和验收标准；无标签且未展开的阶段不可直接执行，须先拆出子步骤（简单阶段允许只拆 1 个实际任务）。
- **子步严格二选一**：可执行任务只允许 **`[AI]`** 或 **`[人工]`**。需要「AI 准备 → 人工操作 → AI 验证」时，必须拆成独立连续的小步骤，彻底取消 `AI→人工` 混写。
- **短句看板体**：目标 **≤ 16 字**（中文按 1 字、连续英文/数字词组按 1 词计），验收 **≤ 25 字**（只写人能直观看到的终态结果），禁塞 CLI 命令、JSONPath、YAML 字段与空话；步骤间留 1 空行。
- **人工操作 vs 验收区分**：遇到 `[人工]` 步停靠后，你完成后回复 **`1.2 已操作完成，请核验`**（由 AI 核实推进为 `[?]`），待确认无误后再回复 **`验收通过 1.2`**（正式标 `[x]`）。

### 2. 入门样例与实战样例
- **3 步极简入门**（推荐新手先看）：[`examples/quickstart/plans/`](file:///Users/cc/Desktop/justplan/examples/quickstart/plans/PLAN.md) — 展示 `1.1 [AI]` → `1.2 [人工]` → `1.3 [AI]` 依赖与停靠。
- **K3s 生产部署实战**：[`examples/sub2api-k3s/plans/`](file:///Users/cc/Desktop/justplan/examples/sub2api-k3s/plans/PLAN.md) — 展示两层递归子目录、派生受阻 `[!]`、加密密钥约束与历史归档。

### 3. `plans/PLAN.md` 底部固定协作约定
```markdown
## 协作约定
1. 只执行指定步骤，先读祖先约束与本步验收标准。
2. 遇人工边界、阻塞或范围终点立即停止。
3. 完成仅标 `[?]`，明确人工验收后方可标 `[x]`。
4. 先更新所属 `PLAN.md`，再同步祖先与 `PROGRESS.md`；无法同步时报告差异。
```

### 4. 用 `/swarm` 或其他 AI 执行某一步 & `/plans/` Git 隔离
- **跨 Agent 入口规则（在宿主实际加载对应入口文件时生效）**：`justplan-init` 立项确认时，会在草案中预览并按你所选宿主在项目根目录写入受管规则块（默认 `AGENTS.md`，并按需同步至未通过 `@AGENTS.md` 引用的 `CLAUDE.md` 或 `GEMINI.md`，保留受管块外全部原有内容）。显式调用任一 `justplan-*` 按对应 Skill 权限执行与写回；外部执行器及其子 Agent 一律只读 `plans/`，不改计划文件。
- **`/plans/` Git 忽略（减少未追踪计划参与日常提交与合并）**：立项时若检测到 Git 仓库，默认在 `.gitignore` 追加锚定受管块 `# justplan:start` → `/plans/` → `# justplan:end`（仅忽略当前工作区根下的 `plans/`，不误伤 `src/plans/` 等业务子目录；不想改 `.gitignore` 时可选经 `git rev-parse --git-path info/exclude` 解析的本地 `info/exclude`，同仓多子项目按条目隔离互不覆盖），并在写后执行 `git check-ignore -v` 与 `git ls-files` 验证实际生效。
  > **边界提示**：取消追踪（`git rm -r --cached`）仅作用于当前分支索引；若切换到仍追踪 `plans/` 的旧分支，`git checkout` 默认可能覆盖本地被忽略的同名文件，切换旧分支前请先检查目标分支树并备份本地计划；各分支均未追踪时，同一工作目录的 `plans/` 会跨分支沿用（不会自动按分支隔离）。
- **存量接入与安全退出**：已有 `plans/` 的老项目或准备卸载时，可通过 `justplan-init` 独立接入、更新或仅移除本项目的受管块/条目（无受管块时直接无操作，绝不删除整个 `AGENTS.md` / `.gitignore`）。
- **用 `/swarm` 集中火力执行单个 `[AI]` 叶节点**（多步或含 `[人工]` 步的容器编排建议用 `justplan-run`）：
  ```text
  /swarm 请按 plans/ 中的 [AI] 叶节点 1.2.1 执行开发（先读 plans/PLAN.md、plans/PROGRESS.md 及 1.2.1 沿线全部祖先计划，核对目标状态与依赖；无论共享工作区还是独立 worktree/clone，都必须把目标范围、祖先约束、验收标准与“禁止改动 plans/”写入每个 worker 简报；若 worker 使用独立副本无法读取被 Git 忽略的本地 plans/，额外附上状态与依赖核验的只读快照；完成后返回可复核产物与验证证据）
  ```
- **核对与验收收尾**：外部执行完成后，运行 `用 justplan-check 核对 1.2.1` → 输出逐叶差异表，证据充分且经你确认后对齐 `[?]`（运行态或证据不足项保持原状）→ 逐项确认叶节点 `验收通过 1.2.1`（`[?] → [x]`）；待同一父阶段下全部子步 `[x]` 后，再做父级整体验收。

---

## 五、工程安全与维护参考

### 1. 状态汇总、写入与恢复机制
- **唯一事实来源**：每个步骤的权威状态、锁定决策与异常复盘只归所属 `PLAN.md` 持有；`plans/PROGRESS.md` 为可重建的派生总表，冲突时一律以所属 `PLAN.md` 为准。
- **父节点汇总优先级**：
  1. 父级自身整体验收打回 `[!]` 优先保留，直至父级问题解决；
  2. 父节点已验收 `[x]` 且子步仍 `[x]`、未发生实质变更时保持 `[x]`，不回退为 `[?]`；
  3. 常规派生：任一子步 `[!]` → `[!]`；全 `[ ]` → `[ ]`；全 `[x]` → `[?]`（仅显式标注 `[汇总]` 的纯容器直接 `[x]`）；其余混合 → `[~]`。
- **五步固定写入与并发提示**：写前按写入粒度重读比对快照（尽力拦截外部并发改动；同项目保持单一写计划窗口）→ 改权威 `PLAN.md`（拆分时先写子再加父指针）→ 自底向上汇总祖先 → 任何派生字段变化均同步 `PROGRESS.md` → 回读核对并刷新快照。
- **跨窗口恢复上下文**：`justplan-run` 开跑前在 `PROGRESS.md` 顶部记录 `- **执行上下文**：范围 ... | 终点 ... | 停靠 ...`，上下文压缩或换窗口后重读恢复，防止越界。
- **冻结 ID 与废弃登记**：步骤 ID 永久稳定，绝不自动重编号；废弃/替换须先出「保留 / 替换 / 废弃」表（含受影响后代与子目录），写入 `## 已废弃步骤（编号永不复用）`，废弃子目录保留在磁盘并自动排除出孤立目录检测。
- **里程碑归档与本地清理**：仅当所有活跃顶层步骤全为 `[x]` 且用户确认后，将当前 `PLAN.md`、`PROGRESS.md`、活跃子目录及本轮已废弃子目录一并移入 `plans/archive/<里程碑>/` 并重映射外部相对路径；若已验证启用 `/plans/` 的 Git 忽略，本地归档或经二次确认清场重启均不会进入 Git 提交。
- **卸载与项目退出**：`./install.sh uninstall` 仅移除 Skill 目录；若需同步清理项目内的入口规则与 `/plans/` 忽略配置，优先通过 `justplan-init` 移除。若手工清理：对入口文件（`AGENTS.md` / `CLAUDE.md` / `GEMINI.md`）与项目 `.gitignore` 仅删除 `justplan:start` ~ `justplan:end` 受管块并保留块外全部原有内容；对多子项目共享的本地 `info/exclude`，**仅删除当前项目对应的锚定条目**（保留同仓库其他子项目条目），仅当块内无任何剩余条目时才一并删除包装标记。

### 2. `install.sh` 安全边界与选项速查
| 动作 / 选项 / 环境变量 | 说明 |
|---|---|
| `install`（默认） / `uninstall` / `--uninstall` | 预暂存校验安装/更新，或安全卸载 5 个受管目录 |
| `--agent <name>` / `--agent=<name>` | 按预设安装到 `agents`/`antigravity`/`claude`/`codex`/`cursor`/`project`（与 `--target` 互斥） |
| `--target <dir>` / `--target=<dir>` | 自定义目标目录；优先级：`--target` / `--agent` > `JUSTPLAN_TARGET_DIR` > `~/.agents/skills` |
| `--force` | 安装时覆盖未托管同名目录；**卸载时（高危）也会删除未托管的 5 个白名单同名目录** |
| `--dry-run` / `-h` / `--help` | 预演路径与冲突检查（不改磁盘）/ 查看完整帮助 |

- **Fail-Closed 运行前提**：依赖 `python3` 与内核/文件系统独占重命名（macOS `renameatx_np(RENAME_EXCL)` / Linux `renameat2(RENAME_NOREPLACE)`）；预检或锁内探针不通过时立即非零退出，绝不退化为非独占 `mv`。
- **白名单与归属约定**：严格只操作 5 个具名目录；通过真实非符号链接文件 `.justplan-managed`（含 `package=justplan`、`skill=<name>`）防止误覆盖用户自定义 Skill。
- **信号安全回滚与源码重叠拦截**：拒绝 `/` 及与本仓库重叠的目标路径；使用 `.justplan-install.lock` 串行化协同写入，并在 `SIGINT`/`SIGTERM` 或独占移动失败时基于磁盘实际状态回滚或保留非空备份目录。

---

## 六、仓库结构

```text
/Users/cc/Desktop/justplan/
├── README.md
├── install.sh
├── skills/
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
└── examples/
    ├── quickstart/plans/            # 3 步极简入门样例（新手推荐）
    └── sub2api-k3s/plans/           # K3s 生产部署进阶样例（含两层嵌套与归档）
```
