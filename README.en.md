<h1 align="center">justplan</h1>

<p align="center">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea44f?style=flat-square" alt="MIT License" /></a>
  <a href="https://www.skills.sh/ccluckysun/justplan"><img src="https://img.shields.io/badge/skills.sh-justplan-6f42c1?style=flat-square" alt="skills.sh justplan" /></a>
  <img src="https://img.shields.io/badge/Zero%20Dependencies-yes-0a7bbb?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/agents-Claude%20Code%20%C2%B7%20Codex%20%C2%B7%20Cursor%20%C2%B7%20Antigravity-f59e0b?style=flat-square" alt="Claude Code, Codex, Cursor, Antigravity" />
</p>

<p align="center">
  <strong>Readable plans. Controllable AI.</strong> Decoupled planning and acceptance gates built for humans and orchestrators like <strong>Orca Bot</strong>.
</p>

<p align="center">
  <a href="./README.md">中文</a> · English · <a href="./LICENSE">MIT License</a>
</p>

<p align="center">
  <a href="#quickstart">60-second quickstart</a> ·
  <a href="#story">Real comparison</a> ·
  <a href="#comparison">Compare approaches</a> ·
  <a href="#trust">Security</a> ·
  <a href="#workflow">How it works</a> ·
  <a href="#entry-points">Five entry points</a> ·
  <a href="#reference">Reference</a>
</p>

<a id="quickstart"></a>
## 60-second, three-step quickstart

### 1. Install in one line

**Claude Code plugin**

```text
/plugin install justplan-en --marketplace ccLuckysun/justplan
```

**Codex / Cursor / Antigravity & other agents (macOS / Linux, Python 3)**

```bash
tmp_dir="$(mktemp -d)"
git clone --depth 1 https://github.com/ccLuckysun/justplan.git "$tmp_dir/justplan"
"$tmp_dir/justplan/install.sh" --agent codex --lang en
```

Replace `codex` after `--agent` with `cursor`, `antigravity`, `agents`, or `project`.

<details>
<summary>Other install options (Windows / skills.sh CLI / Ask your AI)</summary>

<br />

**Windows**

Copy the five `justplan-*` directories under the repository's `skills-en/` directly into the host skills directory. The skill files have no runtime dependencies.

**skills.sh CLI**

`npx skills add ccLuckysun/justplan` currently installs the Chinese `skills/` directory. For English skills, use the Claude Code plugin or the --lang en installer above.

**Ask your AI**

Ask your AI to download https://github.com/ccLuckysun/justplan.git, choose a target host such as `--agent codex`, run `./install.sh --lang en --dry-run` first, then install and verify the five English skills.

</details>

### 2. Tell your Agent one sentence

```text
/justplan-init, create a plan from our conversation so far
```

### 3. Execute and accept

```text
/justplan-run 1
```

Inspect the evidence beside `[?]`, look at the deliverable, then reply:

```text
Accept 1
```

<small>If your host does not autocomplete <code>/</code>, write the skill name directly, such as <code>justplan-init</code>.</small>

<p align="center">
  <img src="./assets/demo.gif" alt="30-second terminal demo: initialize a plan, execute one step, inspect evidence, and accept it" width="100%" />
</p>

<p align="center">Reproducible example: <a href="./examples/quick-demo/">examples/quick-demo/</a></p>

<a id="story"></a>
## Why not a raw AI plan? A real comparison (487 lines vs 9 steps)

A raw AI output once produced a **487-line plan nobody wanted to read**. `justplan` first shaped the same work into **3 phases and 9 steps**. Each step starts with its owner, goal, expected delivery, and acceptance criteria. I read only **9 lines** and still kept the whole picture, while details and execution could unfold step by step.

<p align="center">
  <img src="./assets/hero.en.png" alt="sub2api Kubernetes multi-replica migration and rollout: a verbose raw AI plan on the left versus justplan's three-phase, nine-step tree with sub-plan pointers and review ownership" width="100%" />
</p>

The image is a real `sub2api` Kubernetes multi-replica migration and rollout example. The left side piles implementation details into a long document. The right side keeps only a readable, interruptible, reviewable structure. Expand details when a step is ready, pause when needed, and resume later instead of trying to finish everything at once.

<a id="comparison"></a>
## justplan vs native Plan Mode and similar tools

| Dimension | justplan | Native Plan Mode / similar tools |
|---|---|---|
| Where the plan lives | Local Markdown in `plans/PLAN.md`, `PROGRESS.md`, and on-demand sub-plans | Often session state, host-specific files, or one-off text, depending on the tool |
| Resume across windows | A resume queue at the root plan lets a new window continue from the files | Often tied to the original window or host implementation, with varying recovery granularity |
| Who accepts the work and whether AI self-review is blocked | The Agent first provides `[?]` and evidence; a human or independent review is required before `[x]` | Some tools let the same Agent mark work complete, with independent acceptance depending on host settings |
| Recursive splitting on demand | Any phase can be expanded to any depth, with details moved into `specs/` when needed | Often expanded once or limited to a few levels, depending on the tool |
| Whether process files pollute Git | Plans go to local `.git/info/exclude` by default and stay out of commits | May write project files or require users to configure ignore rules themselves |
| Lightweight and coordinator-friendly | A pure Markdown plan tree plus acceptance gates, with no executor attached. Orca Bot or another coordinator can read the tree, dispatch one step, and route independent review | Heavy frameworks bundle orchestration and a runtime, which may compete with an existing coordinator |
| Planning and execution decoupled | Delivers a clear, reviewable plan manual. Pair execution freely with `/teamwork`, `/swarm`, native subagents, or an Orca Bot | Tools like `superpowers` often hard-code `subagents` and fixed workflow routines; those routines can become dead weight as hosts evolve |

Many plan tools, including `superpowers`, bind execution to fixed `subagents` or orchestration routines. That can feel convenient at first, but hardcoded workflows become dead weight as coding agents evolve. When a host ships stronger native `/teamwork`, `/swarm`, native subagents, or a multi-agent coordinator, old routines can drag down the result. justplan keeps planning and execution completely decoupled. It produces a clear, reviewable plan manual, then lets you choose the executor: use `/justplan-run 1` for a simple task, or say `/justplan-run 1 using /swarm in parallel` when you want the host's latest native capability. The plan boundaries and acceptance criteria stay in force while the execution method remains current.

### justplan vs `superpowers`

`justplan` and `superpowers` represent two different collaboration philosophies: `superpowers` is a **heavyweight, end-to-end automated engineering pipeline** (write a full spec up front, then run continuously with AI-made rulings), while `justplan` is a **lightweight, human-in-the-loop plan tree** (start with a short frame, expand on demand, and gate progress with evidence).

| Dimension | `justplan` | `superpowers` |
|---|---|---|
| Planning granularity | **Deferred expansion**: starts with a 3–5 step frame and acceptance criteria; expands subtrees with `phase` and adds `specs/` only when needed | **Up-front detailed spec**: specifies exact file paths, signatures, test steps, and per-task commit commands before coding |
| Execution cadence & authority | **Gated and interruptible**: stops at `[?]` for review by default and pauses on `[Human]` or blockers; delegates only when explicitly tagged or opted in | **Continuous execution**: discourages pausing between tasks (`Rulings, not stalls`); the agent resolves ambiguities into a ledger and keeps going |
| Executor coupling | **Fully decoupled**: works with a single agent, `/swarm`, `/teamwork`, native subagents, or Orca Bot without dictating a runtime | **Fixed pipeline**: built around isolated worktrees, TDD (RED→GREEN), and per-task implementer/reviewer subagent fix loops |
| Git behavior | Isolates `plans/` locally via `.git/info/exclude` without touching `.gitignore`; creates no automatic commits during execution | Uses dedicated worktrees and frequent per-task commits; plan files are typically stored inside the repository |
| Scope & manual edits | General multi-step delivery (code, refactors, rollouts, reports); `justplan-check` reconciles manual edits or external agent work read-only | Pure software engineering with strong unit-test/TDD loops; relies on its internal ledger and commit cadence |
| Cost & cross-window resume | Lightweight with a root resume queue; resumes cleanly across windows, models, or agent clients | Fresh subagents and per-task reviews are thorough, with higher token and context overhead |

- **Choose `superpowers`** when requirements are already locked in, the work is pure coding with clear TDD loops, and you want an agent to run end-to-end in an isolated worktree before reviewing the full branch.
- **Choose `justplan`** when requirements evolve step by step, the workflow mixes manual actions, visual/judgment reviews, or non-TDD deliverables, or you want strict commit/acceptance control with easy handoffs across windows and models.
- The two approaches are complementary; pick one per task rather than mixing both planning systems at once.

This is a high-level boundary comparison. Exact behavior depends on the host version and configuration.

### Who it is for

- People and teams that want stages, goals, and expected delivery clear before expanding details on demand.
- Teams that want Orca Bot or another coordinator (`/swarm`, a multi-agent workflow) to read the tree and dispatch one step at a time, while execution agents provide `[?]` evidence and an independent reviewer or human gates `[x]`.
- Work that can advance one or two steps at a time. Pause naturally at `[Human]` or when context or quota changes, then resume later without aiming for one-shot full automation.

<p align="center">
  <img src="./assets/orca-bot-demo.en.gif" alt="Orca Bot coordinator demo, with the live progress tree on the left and Codex dispatch, evidence, and acceptance on the right" width="100%" />
</p>

<p align="center"><em>Six scenes: 1/6 Send <code>/justplan-run 1 in delegated mode</code>, let dp read the plan and lock the queue → 2/6 Read <code>plans/PLAN.md</code> and dispatch Codex for 1.1 → 3/6 Codex returns <code>[?]</code> evidence, machine check sees <code>pytest 14 passed</code>, writes <code>[x]</code>, and dispatches 1.2 → 4/6 Codex stops at <code>[?]</code> while Claude independently reviews 1.2 → 5/6 Review passes as <code>[x]</code> and Codex gets 1.3 → 6/6 An 896px screenshot arrives and the run pauses for a human visual check.</em></p>

### Who it is not for

- One-off scripts that are written and discarded without a later acceptance step.
- Pure Q&A, research notes, or conversations that only need an immediate answer.
- Casual exploration where no acceptance gate is needed.

Those cases are lighter with the host's normal chat flow. justplan fits deliverables that need staged progress, evidence, and a human control point.

<a id="trust"></a>
## Safety and trust boundaries

- During plan execution and state maintenance, justplan touches only `plans/` and, **after the user confirms**, `.git/info/exclude`.
- justplan never silently deletes files or edits business code. When an Agent executes a business step, it still stays within the user's authorized scope and presents evidence before acceptance.
- The five skills are pure Markdown instructions with zero runtime dependencies and zero outbound telemetry. The installer supports `--dry-run`; see [SECURITY.md](./SECURITY.md) when in doubt.
- Every cleanup, overwrite, or removal action lists its targets and requires a second confirmation. “Executed” is never treated as “accepted.”

<a id="workflow"></a>
## How it works

AI development is a black box. You do not know why it changed something or whether it is actually done. Hand everything over and you tend to get code that runs but that nobody asked for. justplan breaks the black box into **small steps you can read, interrupt, and accept**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/workflow-architecture.en.dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/workflow-architecture.en.light.svg" />
    <img src="./assets/workflow-architecture.en.light.svg" alt="justplan workflow overview: Stage 0 kickoff and .git/info/exclude local isolation, the plan tree data model on the left, on-demand entry points and the acceptance gate loop on the right, and final milestone archiving" width="100%" />
  </picture>
</p>

**Set the frame first instead of sweating details up front.** Write the goal and a few big steps, including who owns each step and what counts as done. Anything whose scope is unsettled stays a phase until it is time to expand it.

**Keep splitting until the work is certainly doable.** Any level can be expanded to any depth. Details are captured on demand in `plans/specs/<ID>.md` as the basis for that step.

**Every completed step has an acceptance gate.** The Agent marks a finished step `[?]` with evidence. An untagged leaf becomes `[x]` only after you inspect the result and say “Accept.” If it is not good enough, reject just that step for targeted rework.

**Progress survives a new window or a used-up quota.** Progress lives in plain Markdown under `plans/`. Multi-step runs maintain a resume queue in the root `plans/PLAN.md`, so a recovered or brand-new window can read the files and continue.

**Plans stay local and out of Git.** `plans/` is kept out of the repository by default through Git's local `info/exclude`, without changing `.gitignore`. The run creates no commits, so you can commit business code cleanly after acceptance.

<p align="center">
  <img src="./assets/git-isolation.en.png" alt="Terminal transcript: plans/ exists while git status is clean, and git check-ignore shows .git/info/exclude is ignoring it" width="100%" />
</p>

## How to use it

Using “monthly report release” as the example, a handful of sentences run the whole flow:

| You say | What happens |
|---|---|
| `/justplan-init, plan the monthly report.`<br />Organize the data sources first, let me review the report, and confirm the release channel last. | After user confirmation, writes the local `info/exclude` to ignore `plans/`, then generates `plans/PLAN.md` and `plans/PROGRESS.md` |
| `/justplan-run 1` | The root `[AI]` leaf runs to `[?]` with evidence and waits for you |
| `Accept 1` | It marks `[x]` only after you have looked at the deliverable |
| `/justplan-phase 2, split data export and notifications` | Writes `plans/02-report-release/PLAN.md` and only splits the step |
| `/justplan-run 2` | Executes `2.1` to `[?]`, then pauses at `[Human] 2.2` for your review |
| `2.2 done, please verify` | Triggers verification only; the item remains `[?]` until a separate acceptance step. |
| `Accept 2.1 and 2.2, then continue with 2.3` | Marks both `[x]`, then runs `2.3` |

### Delegated acceptance and resume queues

After the planning draft is confirmed, an `[AI]` leaf may carry one mutually exclusive `[auto-check]` or `[review-accept]` tag. An untagged leaf still defaults to human acceptance. Strict mode auto-releases only user-authorized `[auto-check]` leaves. A `[review-accept]` leaf includes an independent review opinion for a human decision. Managed mode must be explicitly selected for the run, and both independent reviews must pass before automatic release. The resume queue advances only listed leaves. When one leaf blocks, it can continue with independent queued leaves and never starts a leaf outside the queue.

The Agent stops and waits at a manual operation. Acceptance alone never advances the queue: `2.3` depends on both `2.1` and `2.2`, so accept them and explicitly ask `/justplan-run` to continue. A bare “ok” is never interpreted as both “operation done” and “accepted.”

A small project usually has just `plans/PLAN.md` and `plans/PROGRESS.md`. Complex projects grow sub-plan directories, `specs/` for confirmed details, `reviews/` for temporary previews, and `archive/` for archives only when needed.

<a id="entry-points"></a>
## Five entry points

There is no required order. Pick the entry point that matches the job. Simple tasks usually need only `/justplan-init` and `/justplan-run`.

| Entry point | When to use it | You can just say |
|---|---|---|
| [justplan-init](./skills-en/justplan-init/SKILL.md) | Kick off a project, see overall progress, adjust top-level steps, batch-accept, or archive a milestone | `/justplan-init, create a plan from our conversation so far` |
| [justplan-discuss](./skills-en/justplan-discuss/SKILL.md) | Fill in scope, boundaries, or acceptance criteria for a step | `/justplan-discuss 1.2, clarify edge cases and acceptance criteria` |
| [justplan-phase](./skills-en/justplan-phase/SKILL.md) | Expand any level into a sub-plan, or rework a subtree | `/justplan-phase 2, split data export and notifications` |
| [justplan-run](./skills-en/justplan-run/SKILL.md) | Execute or resume a leaf, subtree, or range; accept or reject | `/justplan-run 1` · `Accept 1` |
| [justplan-check](./skills-en/justplan-check/SKILL.md) | Gather evidence read-only after external or manual changes and align status | `/justplan-check 1, verify the changes just made` |

## Advanced installation and maintenance

<details>
<summary><b>Show install parameters, project-local installation, and uninstall</b></summary>

<br />

Run manual installation from the repository root:

```bash
./install.sh --agent claude --lang en       # Claude Code
./install.sh --agent codex --lang en        # Codex CLI
./install.sh --agent antigravity --lang en  # Antigravity
./install.sh --agent cursor --lang en       # Cursor
./install.sh --agent agents --lang en       # universal ~/.agents/skills
```

For one project only, run this from the target project directory:

```bash
/path/to/justplan/install.sh --agent project --lang en
# ./.agents/skills in the current project
```

| `--agent` | Install directory |
|---|---|
| `agents` (default) | `~/.agents/skills` |
| `claude` | `~/.claude/skills` |
| `codex` | `~/.codex/skills` |
| `antigravity` | `~/.gemini/config/skills` |
| `cursor` | `~/.cursor/skills` |
| `project` | `./.agents/skills` (current project) |

- `--dry-run` runs preflight checks and previews actions without writing; remove it after review.
- `--target /path/to/skills` selects a custom directory and is mutually exclusive with `--agent`.
- `--lang zh|en` selects the Chinese or English skills, with `zh` as the default.
- `./install.sh --agent codex --uninstall --dry-run` previews uninstall; remove `--dry-run` after review.
- Use `--force` only after checking the target. It overwrites or removes unmanaged directories with the same names.
- The script serializes concurrent installs with a local lock. On recoverable failures it preserves backups and attempts a rollback without another flag.
- `./install.sh --help` lists the full parameter, lock, and rollback behavior.
- When leaving a project, remove only this project's legacy managed block in `info/exclude`, from `# justplan:start` to `# justplan:end`, and preserve other projects and content outside the block.

`install.sh` requires `python3` and exclusive-rename support on macOS/Linux. Switching languages updates managed skills in place and does not migrate language markers in existing `plans/` files.

</details>

<a id="reference"></a>
## Reference

<details>
<summary><b>What plan files look like</b></summary>

<br />

The node syntax is identical in the root plan and in sub-plans at any depth:

- A leaf tagged `[AI]` can be executed directly. `[Human]` pauses after stating the operation and waits for you before verification.
- An item with `→ ./<NN-short-name>/PLAN.md` is a container whose status rolls up from its children.
- An item with neither an owner nor a pointer is a phase to expand before execution.
- An owner tag and a sub-plan pointer never coexist.

A leaf has five states: `[ ]` to do, `[~]` in progress or paused and resumable, `[?]` evidence sufficient and pending acceptance, `[x]` accepted, and `[!]` blocked, failed, or rejected. An untagged leaf needs your explicit acceptance for `[x]`; delegated leaves follow the selected mode and independent-review rules.

**Root `plans/PLAN.md`**

```markdown
# Monthly report release

> **Goal**: Publish the monthly report per the approved basis
> **Constraints**: raw data is read-only

- [x] **1** `[AI]` Organize data sources
  — **Acceptance**: every table traces back to raw data
  - **Verification**: `reports/sources.csv` checked line by line
- [~] **2** Generate and review the report
  — **Acceptance**: charts reviewed, release file complete
  · [spec](./specs/2.md) → `./02-report-release/PLAN.md`
  - **Depends on**: `1` accepted
- [ ] **3** `[Human]` Confirm the release channel
  — **Acceptance**: channel owner confirmed

> Resume queue: 2.1, 2.2, 2.3 | Current: 2.2
```

**Sub-plan `plans/02-report-release/PLAN.md`**

```markdown
# 2 Generate and review the report

- [?] **2.1** `[AI]` Generate the report draft
  — **Acceptance**: all three charts use 10k CNY units
  and label their sources
  - **Verification**: `reports/draft.md` re-checked for unit conversion
    and the three sources match the data inventory
- [~] **2.2** `[Human]` Review the report content
  — **Acceptance**: charts match the body text, no open comments
  - **Depends on**: `2.1` output ready
  - **Note**: draft delivered, waiting for the reviewer to check each chart
- [ ] **2.3** `[AI]` Verify the complete release file
  — **Acceptance**: PDF exported from the approved final
  and complete and readable
  - **Depends on**: `2.1`, `2.2` accepted
```

**On-demand spec `plans/specs/2.md`**

```markdown
## Confirmed Requirements
- All three charts show amounts in 10k CNY units.
  The data source is listed below each chart.
- Human review covers the three charts and the corresponding body text.

## Reference Context
- Source data is in CNY units; see `reports/sources.csv`, checked on 2026-12-15.
```

Only `## Confirmed Requirements` binds execution and acceptance; child levels inherit ancestor requirements. `## Reference Context` and `## Open Questions` are written only when they have content, with no empty sections or files.

**Board `plans/PROGRESS.md`**

```markdown
# Progress Overview

- **Current**: `2.2` Review the report content (pending human review)
- **Pending acceptance**: `2.1` Generate the report draft

## Progress Tree
- [x] **1** `[AI]` Organize data sources
- [~] **2** Generate and review the report → `./02-report-release/PLAN.md`
  - [?] **2.1** `[AI]` Generate the report draft
  - [~] **2.2** `[Human]` Review the report content
  - [ ] **2.3** `[AI]` Verify the complete release file
- [ ] **3** `[Human]` Confirm the release channel
```

`PROGRESS.md` is for navigation only. Before executing, use the root `PLAN.md`, its ancestors, and the plan that owns the target.

</details>

<details>
<summary><b>Working with /swarm, sub-agents, and other executors</b></summary>

<br />

`/justplan-run` owns plan status and gates. `/swarm`, `/teamwork`, or async sub-agents own execution capacity; the two do not conflict.

- When dispatching through `/justplan-run`, the main Agent marks the target leaf `[~]` and attaches a complete brief.
  Every worker must treat all of `plans/` as read-only.
- When an independent worktree or clone cannot see locally ignored `plans/`, the main Agent attaches a read-only plan and spec snapshot.
- After external or manual development, use `/justplan-check` to gather evidence read-only and write `[?]` only after the difference table is confirmed. Alignment leaves a separate acceptance step.

If you often bypass `/justplan-run` and call bare `/swarm`, you can optionally put the following into `AGENTS.md`. `/justplan-init` itself never touches host entry files:

```markdown
## When calling an external executor directly
- Start only one user-specified leaf that is `[ ]` and tagged `[AI]`.
  Never take over a task in progress.
- Read the root plan, ancestors, the step's plan, and linked specs.
  If local plans are missing, require a complete read-only snapshot.
- Verify dependencies, delivery format, and acceptance conditions.
  Stop at a manual step, a conflict, or an unresolved blocker.
- Give every collaborator the target ID, goal, and ancestor constraints.
  Include applicable specs, dependency checks, and delivery format.
  Include acceptance conditions and stop rules.
- Treat all of `plans/` as read-only.
  Never modify a plan, spec, preview, or progress file.
- Return the actual deliverables, verification evidence, and unfinished items.
```


</details>

<details>
<summary><b>Re-splitting, deprecation, archiving, and Git isolation</b></summary>

<br />

- **Stable numbering and deprecation**: keep IDs when reordering within a milestone, and assign a new number above all active and deprecated siblings. Explain retained results and changed dependencies before re-splitting. Old files stay in place and a deprecated parent covers its descendants, with a note at the end of the owning plan:
  ```markdown
  ## Deprecated
  - ~~**2.4**~~ → `2.5` (was: `./04-old-plan/PLAN.md`)
  ```
- **Preview files**: show the deliverable, code excerpt, diff, or viewable page directly before asking for acceptance. Create `plans/reviews/<ID>/` only when the host cannot show what needs review, and it does not affect entering `[?]`.
- **Milestone archiving**: when the active top level is non-empty, all items are `[x]`, and the root has no resume queue, have `/justplan-init` move the complete structure into a new `plans/archive/<milestone>/` and verify internal links. Existing archives and business artifacts stay in place. Permanent deletion requires a second confirmation.
- **Git isolation**: in a Git work tree, `/justplan-init` locates the real `.git/info/exclude` with `git rev-parse --path-format=absolute --git-path info/exclude`, verifies the ignore, and preserves entries for other projects. You can also ask it to skip this. If the team needs a shared rule, add `/plans/` to the project's `.gitignore` yourself, and justplan will not modify the project's `.gitignore`.
- **Tracked files**: an ignore rule does not untrack files. If `plans/` is tracked, list it and warn first. Run `git rm -r --cached -- plans/` only after explicit confirmation and an unchanged recheck, then report what remains tracked.

</details>

## Repository structure

```text
justplan/
├── .claude-plugin/                # Claude Code plugin and marketplace files
├── .github/                       # CI and issue/PR templates
├── .gitattributes                 # GitHub Linguist settings
├── assets/                        # README images and HTML sources
│   ├── hero.png / hero.en.png     # Kubernetes planning comparison
│   ├── demo.gif                   # 30-second quickstart demo
│   ├── orca-bot-demo.gif / orca-bot-demo.en.gif  # Orca Bot dispatch demo
│   ├── workflow-architecture.{light,dark}.svg    # Workflow & plan tree SVGs (plus .en)
│   ├── social-preview.png         # 1280x640 share image
│   └── git-isolation.png / git-isolation.en.png
├── examples/quick-demo/          # reproducible minimal example
├── skills/                       # Chinese skills
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
├── skills-en/                    # English skills
│   ├── .claude-plugin/           # English plugin manifest and icon
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
├── install.sh                    # install and uninstall (--lang zh|en)
├── skills.sh.json                # skills.sh grouping manifest
├── CHANGELOG.md                  # release history
├── CONTRIBUTING.md               # contribution and bilingual rules
├── SECURITY.md                   # security model and reporting channel
├── LICENSE                             # MIT License
├── README.md                          # Chinese
└── README.en.md                      # English
```
