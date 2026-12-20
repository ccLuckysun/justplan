<h1 align="center">justplan</h1>

<p align="center">
  Settle the plan before the work starts, give AI small steps to execute, then review and accept each result yourself.<br />
  Sketch the frame first and split on demand, review the result before approving, and keep the process out of Git.
</p>

<p align="center">
  <a href="README.md">中文</a> | English · <a href="LICENSE">MIT License</a>
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#what-problem-it-solves">Why</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#five-entry-points">Five entry points</a> ·
  <a href="#reference">Reference</a>
</p>

<p align="center">
  <img src="assets/hero.en.png" alt="sub2api Kubernetes multi-replica migration and rollout: a verbose raw AI implementation plan on the left versus justplan's controllable three-stage, two-level progress tree with sub-plan pointers and AI, auto-check, review-accept, and Human ownership on the right" width="100%" />
</p>

The image above uses a `sub2api` Kubernetes multi-replica migration and rollout as its example. The left is a long raw AI implementation plan; the right is `justplan`'s clear three-stage, two-level tree with sub-plan pointers and `[AI]`, `[auto-check]`, `[review-accept]`, and `[Human]` ownership.

---

## Install

**Option 1: let AI install it in one sentence.** Copy this to your Claude Code / Codex / Antigravity / Cursor:

```text
Download https://github.com/ccLuckysun/justplan.git to a temp directory and install its 5 Skills in English into your own skills directory (run ./install.sh --lang en --dry-run first to confirm there are no conflicts, then install for real, verify the result, and clean up the temp directory).
```

**Option 2: install via Claude Code Plugin Marketplace.**

```bash
# One-step install on Claude Code 2.1.275+ (older versions: /plugin marketplace add ccLuckysun/justplan first)
/plugin install justplan-en --marketplace ccLuckysun/justplan
```

*(Note: `npx skills add ccLuckysun/justplan` installs the default Chinese edition from `skills/`.)*

**Option 3: install manually.**

```bash
git clone https://github.com/ccLuckysun/justplan.git
cd justplan

./install.sh --agent claude --lang en       # Claude Code
./install.sh --agent codex --lang en        # Codex CLI
./install.sh --agent antigravity --lang en  # Antigravity
./install.sh --agent cursor --lang en       # Cursor
./install.sh --agent agents --lang en       # universal global directory ~/.agents/skills (default)
```

To install into one project only, run the script from that project — not from inside the cloned repository:

```bash
cd /path/to/your-project
/path/to/justplan/install.sh --agent project --lang en   # ./.agents/skills of the current project
```

Add `--dry-run` to preview without writing; drop it to install for real, and re-running updates the installed skills. `install.sh` needs `python3` and a macOS or Linux system that supports exclusive rename.

This page installs the English skills (`skills-en/`). For the Chinese version, see [中文 README](README.md) (`--lang zh`, the default, or copy `skills/justplan-*`).

Prefer not to use the script? The 5 `SKILL.md` files have no runtime dependencies — just copy `skills-en/justplan-*` into your host's skills directory.

Once installed, say "Use justplan-init to plan this project" to your agent and you are off.

---

## What problem it solves

AI development is a black box. You don't know why it made a change, or whether it is actually done. Hand everything over and you tend to get a pile of code that runs but that nobody asked for.

justplan breaks the black box into **small steps you can read, interrupt, and accept**:

**Set the frame first; don't sweat the details up front.**
You don't need implementation details at the start. Write down the goal and a few big steps — whether AI or you does each one, and what counts as done. Anything whose scope isn't settled stays a phase and gets expanded when you actually get to it.

**If it's too big, keep splitting until it's certainly doable.**
Any level can be expanded, to any depth. Every step is small enough to be "certainly doable", so the Agent has no room to improvise inside a step. Details don't go into the plan body; they are written on demand to `plans/specs/<ID>.md` as the basis for that step.

**Every completed step has an acceptance gate.**
When the Agent finishes a step it marks it `[?]` with evidence attached. An untagged leaf becomes `[x]` only after you inspect it and accept it. Delegated leaves follow the mode selected for this run and independent-review rules. If you're not satisfied, reject just that step for targeted rework instead of starting over.

**Progress survives a new window or a used-up quota.**
All progress lives in plain Markdown files under `plans/`. A multi-step run keeps a resume queue line at the end of the root `plans/PLAN.md` recording where execution stopped; a single leaf executed directly writes no queue line and resumes from its own `[~]` status and `Note`. When the quota runs out it just stops, and after you recover — or in a brand-new window — the Agent reads the plan back and continues.

**Plans stay local and out of Git.**
`plans/` is kept out of the repository by default through Git's local `info/exclude` (no change to `.gitignore`, none to `AGENTS.md`). The run produces no commits; you commit the business code cleanly after each round of acceptance.

<p align="center">
  <img src="assets/git-isolation.en.png" alt="Terminal transcript: the plans/ directory exists, git status is clean, and git check-ignore shows it is ignored by .git/info/exclude" width="100%" />
</p>

---

## How it works

Using "monthly report release" as the example, a handful of sentences run the whole flow:

| You say | What happens |
|---|---|
| `Use justplan-init to plan the monthly report release. Organize the data sources first, I'll review the report, and I'll confirm the release channel last.` | Writes the local `info/exclude` to ignore `plans/`, then generates the root `plans/PLAN.md` and `plans/PROGRESS.md` |
| `Use justplan-run to execute 1` | The root-level `[AI]` leaf runs to completion, is marked `[?]` with evidence, and waits for you |
| `Accept 1` | It marks `[x]` only after you've looked at the result |
| `Use justplan-phase to split 2, hand me the draft for review` | Writes the sub-plan `plans/02-report-release/PLAN.md`; it only plans and executes no tasks |
| `Use justplan-run to execute 2` | Executes `2.1` to `[?]`, then pauses at `[Human] 2.2` and waits for you |
| `2.2 done, please verify` | Triggers verification only, **not acceptance**: it checks the result and marks `[?]` |
| `Accept 2.1 and 2.2, then continue with 2.3` | Marks both `[x]`, then runs `2.3` |

The Agent stops and waits whenever it hits a manual step. Accepting on its own never advances the queue: `2.3` depends on both `2.1` and `2.2` being accepted, so you accept them and then explicitly ask `justplan-run` to continue. A bare "ok" is never read as both "done" and "accepted".

### Delegated acceptance and resume queues

After the planning draft is confirmed, an `[AI]` leaf may carry one mutually exclusive `[auto-check]` or `[review-accept]` tag. An untagged leaf still defaults to human acceptance. Strict mode auto-releases only user-authorized `[auto-check]` leaves, and sends `[review-accept]` with an independent review opinion to a human decision. Managed mode must be explicitly selected for this run and can auto-release both after independent review. The resume queue advances only listed leaves. When one leaf blocks, it continues with independent queued leaves and never starts a leaf outside the queue. Plans without delegation tags keep exactly the same acceptance authority, with human confirmation still required. Independent queued-leaf progress around a blocker follows the current `justplan-run` rules.

A small project usually has just two files, `plans/PLAN.md` and `plans/PROGRESS.md`. Only complex projects grow sub-plan directories, `specs/` (confirmed details), `reviews/` (temporary previews), and `archive/` (archives) on demand.

---

## Five entry points

No need to call them in order — pick the one that matches what you need right now. Simple tasks usually only use `justplan-init` and `justplan-run`.

| Entry point | When to use it | You can just say |
|---|---|---|
| [justplan-init](skills-en/justplan-init/SKILL.md) | Kick off a project, see overall progress, adjust top-level steps, batch-accept, archive a milestone | `Use justplan-init to plan this project` |
| [justplan-discuss](skills-en/justplan-discuss/SKILL.md) | Fill in scope, boundaries, or acceptance criteria for a step mid-project | `Use justplan-discuss to refine the chart criteria for 2` |
| [justplan-phase](skills-en/justplan-phase/SKILL.md) | Expand a step at any level into a sub-plan, or rework and re-split a subtree | `Use justplan-phase to split 2.1` |
| [justplan-run](skills-en/justplan-run/SKILL.md) | Execute or resume a leaf, subtree, or range; accept or reject | `Use justplan-run to execute 2` · `Accept 2.1` |
| [justplan-check](skills-en/justplan-check/SKILL.md) | After external AI or manual edits, gather evidence read-only and align status | `Use justplan-check to verify the deliverables of 2.1` |

---

## Reference

<details>
<summary><b>What plan files look like</b></summary>

<br />

The node syntax is identical in the root plan and in sub-plans at any depth:

- A leaf tagged `[AI]` can be executed by AI directly; one tagged `[Human]` means it pauses after stating the operation and waits for you, then verifies once you're done.
- An item with `→ ./<NN-short-name>/PLAN.md` is a container; its status rolls up from its children automatically.
- An item with neither an owner nor a pointer is a phase to expand; it must be split, or have an owner assigned, before it can be executed.
- An owner tag and a sub-plan pointer never coexist.

A leaf has five states: `[ ]` to do, `[~]` in progress or paused and resumable, `[?]` evidence sufficient and pending acceptance, `[x]` accepted, `[!]` blocked, failed, or rejected. An untagged leaf needs your explicit acceptance for `[x]`, while delegated leaves follow the mode selected for this run and independent-review rules.

**Root `plans/PLAN.md`**

```markdown
# Monthly report release

> **Goal**: Publish the monthly report per the approved basis | **Constraints**: raw data is read-only

- [x] **1** `[AI]` Organize data sources — **Acceptance**: every table traces back to raw data
  - **Verification**: `reports/sources.csv` checked line by line
- [~] **2** Generate and review the report — **Acceptance**: charts reviewed, release file complete · [spec](./specs/2.md) → `./02-report-release/PLAN.md`
  - **Depends on**: `1` accepted
- [ ] **3** `[Human]` Confirm the release channel — **Acceptance**: channel owner confirmed

> Resume queue: 2.1, 2.2, 2.3 | Current: 2.2
```

**Sub-plan `plans/02-report-release/PLAN.md`**

```markdown
# 2 Generate and review the report

- [?] **2.1** `[AI]` Generate the report draft — **Acceptance**: all three charts use 10k CNY units and label their sources
  - **Verification**: `reports/draft.md` re-checked for unit conversion; the three sources match the data inventory
- [~] **2.2** `[Human]` Review the report content — **Acceptance**: charts match the body text, no open comments
  - **Depends on**: `2.1` output ready
  - **Note**: draft delivered, waiting for the reviewer to check each chart
- [ ] **2.3** `[AI]` Verify the complete release file — **Acceptance**: PDF exported from the approved final, complete and readable
  - **Depends on**: `2.1`, `2.2` accepted
```

**On-demand spec `plans/specs/2.md`**

```markdown
## Confirmed Requirements
- All three charts show amounts in 10k CNY units, with the data source listed below each chart.
- The human review covers the three charts and the corresponding body text.

## Reference Context
- Source data is in CNY units; see `reports/sources.csv`, checked on 2026-12-15.
```

Only `## Confirmed Requirements` binds execution and acceptance; child levels inherit ancestor requirements. `## Reference Context` and `## Open Questions` are written only when they have content — no empty sections or files.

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

`PROGRESS.md` is for navigation only. Before executing, the root `PLAN.md`, the ancestors along the way, and the plan that owns the target are authoritative.

</details>

<details>
<summary><b>Working with /swarm, sub-agents, and other external executors</b></summary>

<br />

`justplan-run` owns plan status and gates; `/swarm`, `/teamwork`, or async sub-agents own execution capacity. The two don't conflict.

- When dispatching through `justplan-run`, the main agent first marks the target leaf `[~]`, then attaches a complete brief (unique ID, goal, ancestor constraints, applicable specs, dependency check results, acceptance criteria, delivery format, and stop conditions) and requires every worker to treat **all of `plans/` as read-only**.
- When an independent worktree / clone can't see the locally ignored `plans/`, the main agent attaches a read-only snapshot of the plans and specs.
- After external or manual development is done, use `justplan-check` to gather evidence read-only (no finishing tasks, no previews) and write back `[?]` only after the difference table is confirmed. Alignment is not acceptance.

If you often bypass `justplan-run` and call bare `/swarm` directly, you can optionally put the following into `AGENTS.md`. `justplan-init` itself never touches host entry files:

```markdown
## When calling an external executor directly
- Start only one user-specified leaf that is `[ ]` and tagged `[AI]`; never take over a task in progress.
- Read the root plan, ancestors, the step's plan, and linked specs. If local plans are missing, a complete read-only snapshot is required.
- Verify dependencies, delivery format, and acceptance conditions. Stop at a manual step, a conflict, or an unresolved blocker.
- Give every collaborator the target ID, goal, ancestor constraints, applicable specs, dependency check results, delivery format, acceptance conditions, and stop rules.
- All of `plans/` is read-only: never modify any plan, spec, preview, or progress file.
- Return the actual deliverables, verification evidence, and unfinished items.
```

</details>

<details>
<summary><b>Re-splitting, deprecation, archiving, and Git isolation</b></summary>

<br />

- **Stable numbering and deprecation**: reordering within a milestone keeps IDs; a new number is greater than the maximum of all active and deprecated numbers at the same level. Before re-splitting, explain which results are kept or replaced and how dependencies and acceptance change; old files stay in place, a deprecated parent automatically covers its descendants, and one line is recorded at the end of the owning plan:
  ```markdown
  ## Deprecated
  - ~~**2.4**~~ → `2.5` (was: `./04-old-plan/PLAN.md`)
  ```
- **Preview files**: before asking for human acceptance, show the deliverable, code excerpt, diff, or viewable page directly; only when the host cannot show it and review is genuinely needed, generate an intermediate preview in `plans/reviews/<ID>/` (it does not affect entering `[?]`).
- **Milestone archiving**: when the active top level is non-empty and all `[x]` and the root has no resume queue, you can have `justplan-init` move everything, preserving the structure, into a `plans/archive/<milestone>/` that does not yet exist (root plan, overview, active and deprecated subtrees, `specs/`, `reviews/`), then verify internal links. Existing archives and business artifacts stay put; permanent deletion requires a second confirmation.
- **Git isolation**: in a Git work tree, `justplan-init` first locates the real local exclude file via `git rev-parse --path-format=absolute --git-path info/exclude` and verifies the ignore is in effect (`/plans/` at the repo root, `/<rel>/plans/` for a sub-project, keeping other projects' entries in the same repo) before creating plan files. You can also ask it to skip, or explicitly ask for the project `.gitignore` so the team shares it.
- **Tracked files**: an ignore rule does not untrack automatically. If `plans/` is already in the index, the list is shown and a warning given first; only after explicit confirmation, and after a recheck shows the tracked list is unchanged, is `git rm -r --cached -- plans/` run (never with `-f` added on failure), and the list is checked again afterwards to report any paths still tracked. Back up your local plans before switching to an old branch that still tracks `plans/`.

</details>

<details>
<summary><b>Install options and uninstall</b></summary>

<br />

| `--agent` | Install directory |
|---|---|
| `agents` (default) | `~/.agents/skills` |
| `claude` | `~/.claude/skills` |
| `codex` | `~/.codex/skills` |
| `antigravity` | `~/.gemini/config/skills` |
| `cursor` | `~/.cursor/skills` |
| `project` | `./.agents/skills` (current project) |

- Use `--target /path/to/skills` for a custom directory (mutually exclusive with `--agent`, and higher priority than the `JUSTPLAN_TARGET_DIR` environment variable). See `./install.sh --help` for the full set of options.
- Language: `--lang zh|en` (default `zh`; `en` installs the English skills from `skills-en/`). Switching languages updates managed skills in place, without migrating existing `plans/` markers (finish active milestones before switching, or migrate markers first). Uninstall removes managed skills regardless of language.
- Uninstall: `./install.sh --agent codex --uninstall --dry-run` previews first; drop `--dry-run` once confirmed. Uninstall removes only managed skills and skips unmanaged paths with the same name by default; `--force` overwrites on install and deletes those paths on uninstall, so check their contents first.
- When leaving a project, if an older managed block was ever written, you can manually clean up `# justplan:start` ~ `# justplan:end` or `<!-- justplan:start -->` ~ `<!-- justplan:end -->` (in a shared `info/exclude`, delete only this project's entry and keep other entries and everything outside the block).

</details>

---

## Repository structure

```text
justplan/
├── .claude-plugin/                    # Claude Code plugin & marketplace manifests (plugin.json, marketplace.json, icon.png)
├── assets/                            # README images and their HTML sources
│   ├── hero.png / hero.en.png             # sub2api Kubernetes multi-replica planning comparison
│   ├── git-isolation.png / git-isolation.en.png
│   └── src/                           # hero.html, hero.en.html, git-isolation.html, git-isolation.en.html
├── skills/                            # Chinese skills (default)
│   ├── justplan-init/SKILL.md         # kickoff, overview, adjustment, batch acceptance, archiving
│   ├── justplan-discuss/SKILL.md      # mid-project clarification and spec capture
│   ├── justplan-phase/SKILL.md        # recursive expansion at any depth and re-splitting
│   ├── justplan-run/SKILL.md          # execution, pausing, cross-window resume, acceptance
│   └── justplan-check/SKILL.md        # read-only evidence and status alignment after external work
├── skills-en/                         # English skills (same 5, same behavior)
│   ├── justplan-init/SKILL.md
│   ├── justplan-discuss/SKILL.md
│   ├── justplan-phase/SKILL.md
│   ├── justplan-run/SKILL.md
│   └── justplan-check/SKILL.md
├── install.sh                         # cross-host install and uninstall script (--lang zh|en)
├── LICENSE                            # MIT License
├── README.md                          # Chinese
└── README.en.md                       # English
```
