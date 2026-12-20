<h1 align="center">justplan</h1>

<p align="center">
  动工前先定好计划，再按计划分派 AI 逐步执行与验收。<br />
  先搭框架再按需拆分，看过成果再通过，过程不污染 Git。
</p>

<p align="center">
  中文 | <a href="README.en.md">English</a> · <a href="LICENSE">MIT License</a>
</p>

<p align="center">
  <a href="#安装">安装</a> ·
  <a href="#它解决什么问题">为什么</a> ·
  <a href="#怎么用">怎么用</a> ·
  <a href="#五个入口">五个入口</a> ·
  <a href="#参考">参考</a>
</p>

<p align="center">
  <img src="assets/hero.png" alt="sub2api Kubernetes 多副本改造与上线部署：左栏是直接让 AI 写出的冗长实现细节，右栏是 justplan 的三阶段二级进度树、子计划指针与 AI、机检验收、评审验收、人工分工" width="100%" />
</p>

上图以 `sub2api` 的 Kubernetes 多副本改造与上线部署为例：左栏是直接让 AI 写出的冗长实现细节长文，右栏是 `justplan` 清晰可控的三阶段二级进度树，带有子计划指针，以及 `[AI]`、`[机检验收]`、`[评审验收]`、`[人工]` 分工。

---

## 安装

**方式一：一句话让 AI 帮你装。** 把下面这段复制给你的 Claude Code / Codex / Antigravity / Cursor：

```text
帮我下载 https://github.com/ccLuckysun/justplan.git 到临时目录，并安装其中的 5 个中文版 Skill 到你自己的技能目录（先用 ./install.sh --lang zh --dry-run 预演确认无冲突，再正式安装并核验结果，最后清理临时目录）。
```

**方式二：命令行快速安装（Claude Code 插件市场 / skills.sh）。**

```bash
# Claude Code 插件市场（推荐，2.1.275+ 支持一步安装；旧版先执行 /plugin marketplace add ccLuckysun/justplan）
/plugin install justplan --marketplace ccLuckysun/justplan

# 或通过 skills CLI 安装（默认装 skills/ 下的中文版）
npx skills add ccLuckysun/justplan
```

**方式三：手动安装。**

```bash
git clone https://github.com/ccLuckysun/justplan.git
cd justplan

./install.sh --agent claude       # Claude Code
./install.sh --agent codex        # Codex CLI
./install.sh --agent antigravity  # Antigravity
./install.sh --agent cursor       # Cursor
./install.sh --agent agents       # 通用全局目录 ~/.agents/skills（默认）
```

如果只装到某个业务项目，请在目标项目目录下运行脚本（不要在 `justplan` 仓库目录内运行）：

```bash
cd /path/to/your-project
/path/to/justplan/install.sh --agent project   # 当前项目的 ./.agents/skills
```

先加 `--dry-run` 可以只预演不写入；去掉就正式安装，重复运行会更新已装的技能。运行 `install.sh` 需要 `python3`，以及支持独占重命名的 macOS 或 Linux。

不想用脚本也行——5 个 `SKILL.md` 没有任何运行时依赖，直接把 `skills/justplan-*` 复制到宿主的技能目录即可。

本页默认安装中文版（`skills/`）。如需安装英文版，请查看 [English README](README.en.md)（使用 `--lang en` 或复制 `skills-en/justplan-*`）。

装好之后，对 Agent 说一句「用 justplan-init 为这个项目制定计划」就开始了。

---

## 它解决什么问题

AI 开发是个黑盒。你不知道它为什么这么改，也不知道它有没有做完。把一切都交给它，容易得到一堆跑得通但没人要的代码。

justplan 的做法是把黑盒拆成**你能看懂、能打断、能验收的小步**：

**先定框架，别一上来就抠细节。**
不必一开始就纠结实现细节。开局只写清目标和几步大框架——这一步是 AI 做还是你做，做完什么算合格。范围没定死的先留作阶段，等真正要做时再展开。

**太难就继续拆，拆到确定能做出来为止。**
任意一层都能展开，深度不限。每一步都小到「确定能做出来」，Agent 才不会在一步里自由发挥。细则不塞进计划正文，而是按需单独沉淀到 `plans/specs/<ID>.md`，作为那一步的依据。

**每一步完成后都有验收门槛。**
Agent 做完一步会标 `[?]` 并附上证据。未打放权标签的叶需你看过成果并说「验收通过」才变 `[x]`，放权叶按当轮运行模式和独立复核规则处理。不满意就只打回这一步定向返工，不用推倒重来。

**换窗口、换额度都不丢进度。**
进度全部落在 `plans/` 里的纯 Markdown 文件中。多步执行会在根 `plans/PLAN.md` 末尾维护一行续跑队列，记录执行到哪了；直接执行单个叶节点不写队列，只靠自身的 `[~]` 和 `记录` 恢复。额度用完就停，恢复后或开个全新窗口，Agent 读回计划就能接着做。

**计划留在本地，不进 Git。**
`plans/` 默认通过 Git 的本地 `info/exclude` 隔离在仓库之外（不改 `.gitignore`，也不改 `AGENTS.md`）。执行过程不产生任何提交，每一轮达标验收后再由你干净地提交业务代码。

<p align="center">
  <img src="assets/git-isolation.png" alt="终端实录：plans/ 目录存在，但 git status 干净，git check-ignore 显示它被 .git/info/exclude 忽略" width="100%" />
</p>

---

## 怎么用

以「月报发布」为例，几句话跑通整个流程：

| 你说 | 发生什么 |
|---|---|
| `用 justplan-init 规划月报发布。先整理数据源，报告由我审核，最后由我确认发布渠道。` | 先写本地 `info/exclude` 忽略 `plans/`，再生成根 `plans/PLAN.md` 和 `plans/PROGRESS.md` |
| `用 justplan-run 执行 1` | 根级 `[AI]` 叶直接跑完标 `[?]`，附上证据等你确认 |
| `验收通过 1` | 你看过产物后它才标 `[x]` |
| `用 justplan-phase 拆分 2，草稿交给我审阅` | 生成子计划 `plans/02-报告发布/PLAN.md`；只做拆分，不执行任务 |
| `用 justplan-run 执行 2` | 执行 `2.1` 至 `[?]`，然后停在 `[人工] 2.2` 等你核对 |
| `2.2 已操作完成，请核验` | 只触发核验，**不等于验收通过**；核验完标 `[?]` |
| `验收通过 2.1 和 2.2，继续执行 2.3` | 两项均标 `[x]` 后，再运行 `2.3` |

遇到人工操作时 Agent 会停下来等你。仅验收不会自动推进队列：`2.3` 依赖 `2.1` 和 `2.2` 均已验收，需要验收两项后再显式要求 `justplan-run` 继续。一句孤立的「好」不会被同时解释为「操作完成」和「验收通过」。

### 放权验收与续跑队列

规划草案确认后，`[AI]` 叶可选且互斥地标 `[机检验收]` 或 `[评审验收]`，未标仍默认人工验收。严格模式只自动放行用户授权的 `[机检验收]`，`[评审验收]` 须附独立评审意见交人工拍板，托管运行须用户当轮明确指定且两类独立复核通过均可自动放行。续跑队列严格只推进清单内叶，单叶阻塞时继续执行不依赖它的独立叶，绝不启动队列外叶。未打放权标签的旧计划验收权限完全不变（仍须人工确认），队列内独立叶防阻塞推进按 `justplan-run` 现行规则执行。

小项目通常只有 `plans/PLAN.md` 和 `plans/PROGRESS.md` 两个文件。复杂项目才按需长出子计划目录、`specs/`（已确认的细则）、`reviews/`（临时预览）和 `archive/`（归档）。

---

## 五个入口

不必按顺序调用，按眼前要做的事选一个。简单任务通常只用到 `justplan-init` 和 `justplan-run`。

| 入口 | 什么时候用 | 你可以直接这么说 |
|---|---|---|
| [justplan-init](skills/justplan-init/SKILL.md) | 首次立项、看全局进度、调整顶层步骤、批量验收、归档里程碑 | `用 justplan-init 为这个项目制定计划` |
| [justplan-discuss](skills/justplan-discuss/SKILL.md) | 中途给某一步补充范围、边界或验收口径 | `用 justplan-discuss 细化 2 的图表口径` |
| [justplan-phase](skills/justplan-phase/SKILL.md) | 把任意层级的步骤展开为子计划，或返工重拆子树 | `用 justplan-phase 拆分 2.1` |
| [justplan-run](skills/justplan-run/SKILL.md) | 执行或续跑某个叶、子树、区间；验收或打回 | `用 justplan-run 执行 2` · `验收通过 2.1` |
| [justplan-check](skills/justplan-check/SKILL.md) | 外部 AI 或手工改完代码后，只读取证并对齐状态 | `用 justplan-check 核对 2.1 的交付物` |

---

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

只有 `## 已确认要求` 约束执行与验收，子层继承祖先要求；`## 参考上下文` 和 `## 待确认` 有内容才写，不建空节空文件。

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

`justplan-run` 管计划状态与门禁，`/swarm`、`/teamwork` 或异步子 Agent 管执行算力，两者互不冲突。

- 通过 `justplan-run` 派发时，主 Agent 先把目标叶写为 `[~]`，再附完整简报（唯一 ID、目标、祖先约束、适用需求、依赖核验结果、验收标准、交付格式与停止条件），并要求所有 worker **只读整个 `plans/`**。
- 独立 worktree / clone 看不到被本地忽略的 `plans/` 时，主 Agent 会附带只读计划与需求快照。
- 外部或手工开发完成后，用 `justplan-check` 只读取证（不补做任务、不生成预览），确认差异表后才写回 `[?]`。对齐不等于验收通过。

如果你经常绕过 `justplan-run` 直接调用裸 `/swarm`，可以把下面这段自选放进 `AGENTS.md`。`justplan-init` 本身不会改动宿主入口文件：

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

- **稳定编号与废弃**：同一里程碑内改序不换号，新增序号大于同层活动和废弃编号的最大值。重拆前说明保留或替代的成果及依赖验收变化；旧文件原位保留，废弃父项自动覆盖后代，在所属计划末尾记一行：
  ```markdown
  ## 已废弃
  - ~~**2.4**~~ → `2.5`（原路径：`./04-旧方案/PLAN.md`）
  ```
- **预览文件**：请求人工验收前直接展示交付物、代码摘录、差异或可查看图页；仅当宿主无法直看且确需审阅时，才在 `plans/reviews/<ID>/` 生成中间预览（不影响进入 `[?]`）。
- **里程碑归档**：活动顶层非空且全 `[x]`、根无续跑队列时，可让 `justplan-init` 按原结构移入尚不存在的 `plans/archive/<里程碑>/`（含根计划、总览、活动与废弃子树、`specs/`、`reviews/`），移后核验内部链接。既有归档与业务产物留在原处；永久删除须二次确认。
- **Git 隔离**：在 Git 工作树中，`justplan-init` 默认先通过 `git rev-parse --path-format=absolute --git-path info/exclude` 定位真实本地排除文件并验证忽略生效（仓库根写 `/plans/`，子项目写 `/<rel>/plans/`，保留同仓其他项目条目），再创建计划文件。也可要求跳过，或明确指定写进项目 `.gitignore` 供团队共享。
- **已追踪文件**：忽略规则不会自动取消追踪。若 `plans/` 已在索引中，会先列清单并警告；只有明确确认且复查清单未变，才执行 `git rm -r --cached -- plans/`（失败不加 `-f`），执行后再次核查并说明仍受追踪的路径。切到仍追踪 `plans/` 的旧分支前请先备份本地计划。

</details>

<details>
<summary><b>安装选项与卸载</b></summary>

<br />

| `--agent` | 安装目录 |
|---|---|
| `agents`（默认） | `~/.agents/skills` |
| `claude` | `~/.claude/skills` |
| `codex` | `~/.codex/skills` |
| `antigravity` | `~/.gemini/config/skills` |
| `cursor` | `~/.cursor/skills` |
| `project` | `./.agents/skills`（当前项目） |

- 自定义目录用 `--target /path/to/skills`（与 `--agent` 互斥，优先级高于环境变量 `JUSTPLAN_TARGET_DIR`）。完整参数见 `./install.sh --help`。
- 语言：`--lang zh|en`（默认 `zh`；`en` 安装 `skills-en/` 下的英文技能）。切换语言会原地更新受管技能，但不会迁移现有 `plans/` 中的语言标记（建议完成当前里程碑后再切换，或先迁移标记）；卸载不受语言限制。
- 卸载：`./install.sh --agent codex --uninstall --dry-run` 先预览，确认后去掉 `--dry-run`。卸载只移除受管技能，默认跳过未托管的同名路径；`--force` 会在安装时覆盖、卸载时删除这些路径，请先核查内容。
- 退出某个项目时，如曾写入旧版受管块，可手动清理 `# justplan:start` ~ `# justplan:end` 或 `<!-- justplan:start -->` ~ `<!-- justplan:end -->`（共享 `info/exclude` 中只删本项目条目，保留其他条目和块外内容）。

</details>

---

## 仓库结构

```text
justplan/
├── .claude-plugin/               # Claude Code 插件与市场清单（plugin.json、marketplace.json、icon.png）
├── assets/                       # README 配图及 HTML 源文件
│   ├── hero.png / hero.en.png       # sub2api Kubernetes 多副本计划方式对比图
│   ├── git-isolation.png / git-isolation.en.png
│   └── src/                       # hero.html、hero.en.html、git-isolation.html、git-isolation.en.html
├── skills/                       # 中文技能（默认）
│   ├── justplan-init/SKILL.md    # 立项、总览、调整、批量验收与归档
│   ├── justplan-discuss/SKILL.md # 中途需求澄清与细则沉淀
│   ├── justplan-phase/SKILL.md   # 任意深度递归展开与重拆
│   ├── justplan-run/SKILL.md     # 执行、停靠、跨窗口续跑与验收
│   └── justplan-check/SKILL.md   # 外部开发只读取证与状态对齐
├── skills-en/                    # 英文技能（同样 5 个，行为一致）
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
├── install.sh                    # 跨宿主安装与卸载脚本（--lang zh|en）
├── LICENSE                       # MIT License
├── README.md                     # 中文
└── README.en.md                  # English
```
