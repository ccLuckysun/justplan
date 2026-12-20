<h1 align="center">justplan</h1>

<p align="center">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea44f?style=flat-square" alt="MIT License" /></a>
  <a href="https://www.skills.sh/ccluckysun/justplan"><img src="https://img.shields.io/badge/skills.sh-justplan-6f42c1?style=flat-square" alt="skills.sh justplan" /></a>
  <img src="https://img.shields.io/badge/Zero%20Dependencies-yes-0a7bbb?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/agents-Claude%20Code%20%C2%B7%20Codex%20%C2%B7%20Cursor%20%C2%B7%20Antigravity-f59e0b?style=flat-square" alt="Claude Code, Codex, Cursor, Antigravity" />
</p>

<p align="center">
  动工前先定好计划，再按小步分派 AI 执行与验收。<br />
  先搭框架再按需拆分，看过成果再通过，过程不污染 Git。
</p>

<p align="center"><em>Plan first, execute in small steps, and accept evidence before AI moves on.</em></p>

<p align="center">
  中文 · <a href="./README.en.md">English</a> · <a href="./LICENSE">MIT License</a>
</p>

<p align="center">
  <a href="#quickstart">60 秒上手</a> ·
  <a href="#story">真实对比</a> ·
  <a href="#comparison">方案对比</a> ·
  <a href="#workflow">工作方式</a> ·
  <a href="#entry-points">五个入口</a> ·
  <a href="#reference">参考</a>
</p>

<a id="quickstart"></a>
## 60 秒三步上手

### 1. 一行安装

按宿主复制一行即可。`zh` 是中文版，`en` 是英文版。Claude Code 使用插件命令，`npx skills add` 由 skills CLI 直接处理，不调用 `install.sh`；其他宿主命令会用 `mktemp -d` 创建临时目录，从 GitHub 取得仓库并运行安装脚本。

| 宿主 | 中文版 | 英文版 |
|---|---|---|
| Claude Code | `/plugin install justplan --marketplace ccLuckysun/justplan` | `/plugin install justplan-en --marketplace ccLuckysun/justplan` |
| Codex | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent codex --lang zh` | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent codex --lang en` |
| Cursor | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent cursor --lang zh` | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent cursor --lang en` |
| Antigravity | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent antigravity --lang zh` | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent antigravity --lang en` |
| 通用宿主 | `npx skills add ccLuckysun/justplan` | `tmp_dir="$(mktemp -d)" && git clone https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan" && "$tmp_dir/justplan/install.sh" --agent agents --lang en` |

**Windows 用户直接复制 `skills/` 或 `skills-en/` 下的 5 个目录到宿主技能目录即可。** `install.sh` 仅支持 macOS/Linux；这 5 个 `SKILL.md` 没有运行时依赖。

### 2. 对 Agent 说一句

```text
用 justplan-init 为这个项目制定计划
```

### 3. 执行并验收

```text
用 justplan-run 执行 1
```

检查输出中的 `[?]` 证据，确认产物后回复：

```text
验收通过 1
```

<p align="center">
  <img src="./assets/demo.gif" alt="30 秒终端演示：初始化计划、执行一步、查看证据并完成验收" width="100%" />
</p>

<p align="center">可复现样例：<a href="./examples/quick-demo/">examples/quick-demo/</a></p>

<a id="story"></a>
## 为什么不用裸 AI 计划？真实对比（487 行 vs 9 步）

裸 AI 输出过一份 **487 行、没人想读的计划**。`justplan` 把同一件事拆成 **3 个阶段、9 个小步**，每步都有负责人、验收口径和证据；我最后实际只读了 **9 行**，仍然掌握全局，也能在任意一步停下来。

<p align="center">
  <img src="./assets/hero.png" alt="sub2api Kubernetes 多副本改造与上线部署：左栏是裸 AI 输出的冗长计划，右栏是 justplan 的三阶段九步进度树、子计划指针和分工验收" width="100%" />
</p>

上图是真实的 `sub2api` Kubernetes 多副本改造与上线部署案例。左栏把实现细节堆成一篇长文，右栏只保留可读、可打断、可验收的结构，细节在真正需要时再递归展开。

<a id="comparison"></a>
## 与原生 Plan Mode / 同类方案对比

| 对比维度 | justplan | 原生 Plan Mode / 同类方案 |
|---|---|---|
| 计划落盘位置 | `plans/PLAN.md`、`PROGRESS.md` 和按需子计划，都是本地 Markdown | 常见是会话状态、宿主私有文件或一次性文本，落盘方式取决于工具 |
| 能否跨窗口续跑 | 根计划末尾有续跑队列，新窗口读文件即可接着做 | 通常依赖原窗口或宿主实现，跨窗口能力和恢复粒度不一 |
| 谁来验收（是否防 AI 自审） | Agent 只能先给 `[?]` 和证据；人工验收或独立复核后才 `[x]` | 有些方案允许同一 Agent 直接标记完成，是否独立验收取决于宿主设置 |
| 能否按需递归拆分 | 任意阶段可递归展开，深度不限，细节按需进入 `specs/` | 常见是一次性展开或只支持有限层级，具体能力因工具而异 |
| 过程文件是否污染 Git | 默认写入本地 `.git/info/exclude`，计划过程不进入提交 | 可能写入项目文件或依赖用户自行配置忽略规则 |

这是能力边界的高层对照，具体行为仍以宿主版本和配置为准。

### 不适合谁

- 一次性脚本，写完即走且没有后续验收的任务。
- 纯问答、资料整理或只需要一个即时答案的对话。
- 不需要验收门禁、只想随手探索几分钟的任务。

这些场景直接使用宿主的普通对话能力更轻量。justplan 适合有交付物、需要分步推进并希望保留人工控制点的工作。

<a id="trust"></a>
## 安全与信任边界

- 在计划运行与状态维护中，只触碰 `plans/`，以及**经用户确认后**写入的 `.git/info/exclude`。
- justplan 自身绝不静默删除文件或修改业务代码。执行具体业务步骤时，Agent 仍须遵守用户授权范围，并在验收前给出证据。
- 5 个技能是纯 Markdown 指令，零运行时依赖、零外网遥测；安装脚本支持 `--dry-run` 预演，不确定时先看 [SECURITY.md](./SECURITY.md)。
- 任何清理、覆盖或移除动作都应先列出目标并获得二次确认，拒绝把“执行完成”当成“验收通过”。

<a id="workflow"></a>
## 工作方式

AI 开发是个黑盒。你不知道它为什么这么改，也不知道它有没有做完。把一切都交给它，容易得到一堆跑得通但没人要的代码。justplan 把黑盒拆成**你能看懂、能打断、能验收的小步**。

**先定框架，别一上来就抠细节。** 开局只写清目标和几步大框架，说明每步由谁做、做完什么算合格。范围没定死的先留作阶段，等真正要做时再展开。

**太难就继续拆，拆到确定能做出来为止。** 任意一层都能展开，深度不限。细则按需沉淀到 `plans/specs/<ID>.md`，作为那一步的执行依据。

**每一步完成后都有验收门槛。** Agent 做完一步会标 `[?]` 并附上证据。未打放权标签的叶需你看过成果并说“验收通过”才变 `[x]`。不满意就只打回这一步定向返工，不用推倒重来。

**换窗口、换额度都不丢进度。** 进度落在 `plans/` 的纯 Markdown 文件中。多步执行会在根 `plans/PLAN.md` 末尾维护续跑队列，额度用完就停，恢复后或开新窗口都能读回计划继续。

**计划留在本地，不进 Git。** `plans/` 默认通过 Git 的本地 `info/exclude` 隔离在仓库之外，不改 `.gitignore`。执行过程不产生提交，业务代码由你在验收后干净地提交。

<p align="center">
  <img src="./assets/git-isolation.png" alt="终端实录：plans/ 目录存在但 git status 干净，git check-ignore 显示它被 .git/info/exclude 忽略" width="100%" />
</p>

## 怎么用

以“月报发布”为例，几句话跑通整个流程：

| 你说 | 发生什么 |
|---|---|
| `用 justplan-init 规划月报发布。先整理数据源，报告由我审核，最后由我确认发布渠道。` | 经用户确认后写本地 `info/exclude` 忽略 `plans/`，再生成根 `plans/PLAN.md` 和 `plans/PROGRESS.md` |
| `用 justplan-run 执行 1` | 根级 `[AI]` 叶直接跑完标 `[?]`，附上证据等你确认 |
| `验收通过 1` | 你看过产物后它才标 `[x]` |
| `用 justplan-phase 拆分 2，草稿交给我审阅` | 生成子计划 `plans/02-报告发布/PLAN.md`，只做拆分，不执行任务 |
| `用 justplan-run 执行 2` | 执行 `2.1` 至 `[?]`，然后停在 `[人工] 2.2` 等你核对 |
| `2.2 已操作完成，请核验` | 只触发核验，核验结束仍标 `[?]`，须另行验收 |
| `验收通过 2.1 和 2.2，继续执行 2.3` | 两项均标 `[x]` 后，再运行 `2.3` |

### 放权验收与续跑队列

规划草案确认后，[AI] 叶可选且互斥地标 `[机检验收]` 或 `[评审验收]`，未标仍默认人工验收。严格模式只自动放行用户授权的 `[机检验收]`，`[评审验收]` 须附独立评审意见交人工拍板，托管运行须用户当轮明确指定且两类独立复核通过才可自动放行。续跑队列严格只推进清单内叶，单叶阻塞时继续执行不依赖它的独立叶，绝不启动队列外叶。

遇到人工操作时 Agent 会停下来等你。仅验收不会自动推进队列：`2.3` 依赖 `2.1` 和 `2.2` 均已验收，需要验收两项后再显式要求 `justplan-run` 继续。一句孤立的“好”不会被同时解释为“操作完成”和“验收通过”。

小项目通常只有 `plans/PLAN.md` 和 `plans/PROGRESS.md` 两个文件。复杂项目才按需长出子计划目录、`specs/`（已确认的细则）、`reviews/`（临时预览）和 `archive/`（归档）。

<a id="entry-points"></a>
## 五个入口

不必按顺序调用，按眼前要做的事选一个。简单任务通常只用到 `justplan-init` 和 `justplan-run`。

| 入口 | 什么时候用 | 你可以直接这么说 |
|---|---|---|
| [justplan-init](./skills/justplan-init/SKILL.md) | 首次立项、看全局进度、调整顶层步骤、批量验收、归档里程碑 | `用 justplan-init 为这个项目制定计划` |
| [justplan-discuss](./skills/justplan-discuss/SKILL.md) | 中途给某一步补充范围、边界或验收口径 | `用 justplan-discuss 细化 2 的图表口径` |
| [justplan-phase](./skills/justplan-phase/SKILL.md) | 把任意层级的步骤展开为子计划，或返工重拆子树 | `用 justplan-phase 拆分 2.1` |
| [justplan-run](./skills/justplan-run/SKILL.md) | 执行或续跑某个叶、子树、区间；验收或打回 | `用 justplan-run 执行 2` · `验收通过 2.1` |
| [justplan-check](./skills/justplan-check/SKILL.md) | 外部 AI 或手工改完代码后，只读取证并对齐状态 | `用 justplan-check 核对 2.1 的交付物` |

<a id="advanced-install"></a>
## 高级安装与维护

<details>
<summary><b>展开安装参数、项目级安装和卸载说明</b></summary>

<br />

如果希望让 Agent 帮忙安装，可以复制下面这段：

```text
帮我下载 https://github.com/ccLuckysun/justplan.git 到临时目录，先用 ./install.sh --lang zh --dry-run 预演确认无冲突，再正式安装 5 个中文版 Skill，核验结果后清理临时目录。
```

手动安装从仓库根目录运行：

```bash
./install.sh --agent claude --lang zh       # Claude Code
./install.sh --agent codex --lang zh        # Codex CLI
./install.sh --agent antigravity --lang zh  # Antigravity
./install.sh --agent cursor --lang zh       # Cursor
./install.sh --agent agents --lang zh       # 通用全局目录 ~/.agents/skills
```

需要装到单个项目时，请在目标项目目录运行：

```bash
/path/to/justplan/install.sh --agent project --lang zh   # 当前项目的 ./.agents/skills
```

| `--agent` | 安装目录 |
|---|---|
| `agents`（默认） | `~/.agents/skills` |
| `claude` | `~/.claude/skills` |
| `codex` | `~/.codex/skills` |
| `antigravity` | `~/.gemini/config/skills` |
| `cursor` | `~/.cursor/skills` |
| `project` | `./.agents/skills`（当前项目） |

- `--dry-run` 只做预检和预览，不写入文件；确认后去掉它正式安装。
- `--target /path/to/skills` 可指定自定义目录，与 `--agent` 互斥。
- `--lang zh|en` 选择中文版或英文版，默认是 `zh`。
- `./install.sh --agent codex --uninstall --dry-run` 先预览卸载，确认后去掉 `--dry-run`。
- `--force` 只在你核查过目标目录后使用，它会覆盖安装或移除未托管的同名目录。
- 脚本用本地锁串行化并发安装；发生可恢复错误时会保留备份并尝试回滚，不需要额外参数。
- `./install.sh --help` 会列出完整参数、锁与回滚行为。
- 离开项目时，如旧版受管块曾写入 `info/exclude`，只清理本项目的 `# justplan:start` ~ `# justplan:end` 条目，保留其他项目和块外内容。

`install.sh` 需要 `python3`，并依赖 macOS/Linux 的独占重命名能力。切换语言会原地更新受管技能，不会迁移已有 `plans/` 中的语言标记。

</details>

<a id="reference"></a>
## 参考

<details>
<summary><b>计划文件长什么样</b></summary>

<br />

节点语法在根计划和任意深度的子计划里完全一致：

- 叶子标 `[AI]`，AI 可直接执行；标 `[人工]`，说明操作后暂停等你，做完再核验。
- 带 `→ ./<NN-短名>/PLAN.md` 的是容器，状态由子项自动汇总。
- 既无执行方也无指针的是待展开阶段，执行前须先拆开或明确由谁做。
- 执行方与子计划指针不能并存。

叶节点有五态：`[ ]` 待办，`[~]` 进行中或暂停可续，`[?]` 证据充分待验收，`[x]` 已通过，`[!]` 受阻、失败或被打回。未打放权标签的叶只有你明确验收通过才能标 `[x]`，放权叶按当轮运行模式经独立复核后处理。

**根 `plans/PLAN.md`**

```markdown
# 月报发布

> **目标**：按审定口径发布月报 ｜ **约束**：原始数据只读

- [x] **1** `[AI]` 整理数据源 — **验收**：每张表都能追溯到原始数据
  - **验证**：`reports/sources.csv` 已逐条核对
- [~] **2** 生成并审阅报告 — **验收**：图表经审核，发布文件完整 · [需求](./specs/2.md) → `./02-报告发布/PLAN.md`
  - **依赖**：`1` 已验收
- [ ] **3** `[人工]` 确认发布渠道 — **验收**：渠道负责人已确认

> 续跑队列：2.1, 2.2, 2.3 ｜ 当前：2.2
```

**子计划 `plans/02-报告发布/PLAN.md`**

```markdown
# 2 生成并审阅报告

- [?] **2.1** `[AI]` 生成报告草稿 — **验收**：三张图都用万元并标明来源
  - **验证**：`reports/draft.md` 已复核金额换算，三处来源与数据清单一致
- [~] **2.2** `[人工]` 审阅报告内容 — **验收**：图表与正文一致，没有待改意见
  - **依赖**：`2.1` 产出可用
  - **记录**：草稿已交付，等审阅人逐图核对
- [ ] **2.3** `[AI]` 核验完整发布文件 — **验收**：按审定稿导出 PDF，图文齐全可读
  - **依赖**：`2.1`、`2.2` 已验收
```

**按需细则 `plans/specs/2.md`**

```markdown
## 已确认要求
- 三张图统一用万元标示金额，图下列出数据来源。
- 人工审阅覆盖三张图和相应正文。

## 参考上下文
- 数据源以元为单位，见 `reports/sources.csv`，核查于 2026-12-15。
```

只有 `## 已确认要求` 约束执行与验收；子层继承祖先要求。`## 参考上下文` 和 `## 待确认` 有内容才写，不建空节空文件。

**看板 `plans/PROGRESS.md`**

```markdown
# 进度总览

- **当前**：`2.2` 审阅报告内容（待人工审阅）
- **待验收**：`2.1` 生成报告草稿

## 进度树
- [x] **1** `[AI]` 整理数据源
- [~] **2** 生成并审阅报告 → `./02-报告发布/PLAN.md`
  - [?] **2.1** `[AI]` 生成报告草稿
  - [~] **2.2** `[人工]` 审阅报告内容
  - [ ] **2.3** `[AI]` 核验完整发布文件
- [ ] **3** `[人工]` 确认发布渠道
```

`PROGRESS.md` 只供导航。执行前以根 `PLAN.md`、沿途祖先和目标所属计划为准。

</details>

<details>
<summary><b>与 /swarm、子 Agent 等外部执行器协作</b></summary>

<br />

`justplan-run` 管计划状态与门禁；`/swarm`、`/teamwork` 或异步子 Agent 管执行算力，两者互不冲突。

- 通过 `justplan-run` 派发时，主 Agent 先把目标叶写为 `[~]`，再附完整简报，并要求所有 worker **只读整个 `plans/`**。
- 独立 worktree / clone 看不到被本地忽略的 `plans/` 时，主 Agent 会附带只读计划与需求快照。
- 外部或手工开发完成后，用 `justplan-check` 只读取证，确认差异表后才写回 `[?]`。对齐后仍需单独验收。

如果经常绕过 `justplan-run` 直接调用裸 `/swarm`，可以把下面这段自选放进 `AGENTS.md`。`justplan-init` 本身不会改动宿主入口文件：

```markdown
## 直接调用外部执行器时
- 仅启动用户指定的一个 `[ ]` 且标有 `[AI]` 的叶，不接管进行中的任务。
- 读根计划、祖先和本步计划及关联需求。缺本地计划时须有完整只读快照。
- 核实依赖、交付格式和验收条件。遇人工操作、冲突或未决障碍即停。
- 给每个协作者说明目标 ID、目标、祖先约束、适用需求、依赖核验结果、交付格式、验收条件及停止规则。
- 整个 `plans/` 只读，禁止修改任何计划、需求、预览或进度文件。
- 返回实际交付物、验证证据和未完成项。
```


</details>

<details>
<summary><b>重拆、废弃、归档与 Git 隔离细则</b></summary>

<br />

- **稳定编号与废弃**：同一里程碑内改序不换号，新增序号大于同层活动和废弃编号的最大值。重拆前说明保留或替代的成果及依赖验收变化；旧文件原位保留，废弃父项覆盖后代，并在所属计划末尾记录：
  ```markdown
  ## 已废弃
  - ~~**2.4**~~ → `2.5`（原路径：`./04-旧方案/PLAN.md`）
  ```
- **预览文件**：请求人工验收前直接展示交付物、代码摘录、差异或可查看图页；只有宿主无法直看且确需审阅时，才在 `plans/reviews/<ID>/` 生成中间预览，不影响进入 `[?]`。
- **里程碑归档**：活动顶层非空且全 `[x]`、根无续跑队列时，可让 `justplan-init` 按原结构移入尚不存在的 `plans/archive/<里程碑>/`，含根计划、总览、活动与废弃子树、`specs/` 和 `reviews/`，移后核验内部链接。既有归档与业务产物留在原处，永久删除须二次确认。
- **Git 隔离**：在 Git 工作树中，`justplan-init` 默认通过 `git rev-parse --path-format=absolute --git-path info/exclude` 定位真实本地排除文件并验证忽略生效，保留同仓其他项目条目；也可要求跳过。如需团队共享，请自行在项目 `.gitignore` 添加 `/plans/`，justplan 不会代为修改项目 `.gitignore`。
- **已追踪文件**：忽略规则不会自动取消追踪。若 `plans/` 已在索引中，先列清单并警告；只有明确确认且复查清单未变，才执行 `git rm -r --cached -- plans/`，再核查仍受追踪的路径。

</details>

## 仓库结构

```text
justplan/
├── .claude-plugin/               # Claude Code 插件与市场清单
├── .github/                      # CI 工作流与 issue/PR 模板
├── .gitattributes                # 源素材的 GitHub Linguist 属性
├── assets/                       # README 配图、30 秒 demo.gif 及 HTML 源文件
│   ├── hero.png / hero.en.png       # sub2api Kubernetes 多副本计划方式对比图
│   ├── demo.gif                      # 60 秒上手卡片中的 30 秒闭环演示
│   ├── social-preview.png            # 1280×640 对外分享图
│   └── git-isolation.png / git-isolation.en.png
├── examples/quick-demo/          # 可复现的最小样例
├── skills/                       # 中文技能（默认）
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
├── skills-en/                    # 英文技能（同样 5 个，行为一致）
│   ├── .claude-plugin/              # 英文插件清单与图标
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
├── install.sh                    # 跨宿主安装与卸载脚本（--lang zh|en）
├── skills.sh.json                 # skills.sh 技能分组清单
├── CHANGELOG.md                  # 版本变更记录
├── CONTRIBUTING.md               # 贡献与双语同步规范
├── SECURITY.md                   # 安全模型与报告渠道
├── LICENSE                       # MIT License
├── README.md                     # 中文
└── README.en.md                  # English
```
