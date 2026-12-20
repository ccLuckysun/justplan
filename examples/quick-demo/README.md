# quick-demo

一个可直接浏览的最小 `justplan` 样例。它把安装、计划、执行、人工验收和 Git 隔离串成一条可复现路径。

## 中文：60 秒跑通

```bash
cd examples/quick-demo
npx skills add ccLuckysun/justplan
```

依次在支持 `justplan` 的 Agent 窗口中执行：

1. `Use justplan-init to plan this task`。预期生成或读取 `plans/PLAN.md`，看到 3 个阶段和 `[ ]` 进度树。
2. `Use justplan-run to run step 1.1`。预期执行 `plans/specs/1.1.md` 中的单步，写入 `plans/PROGRESS.md`，并在有实测证据后停在 `[?]`。
3. 查看证据后输入 `Approve 1.1`。预期 `1.1` 变为 `[x]`，续跑队列指向 `1.2`，换窗口也能恢复。
4. 运行 `git status`。预期显示 `nothing to commit, working tree clean`。`plans/` 已由 `.git/info/exclude` 隔离时不会污染业务树。

每一步对应的预期文件如下：

| 步骤 | 预期产物 |
| --- | --- |
| 初始化 | `plans/PLAN.md`、`plans/01-run/PLAN.md` |
| 执行 1.1 | `plans/PROGRESS.md` 与样例输出 |
| 人工验收 | `1.1` 的 `[?] → [x]` 记录和下一步队列 |

## English: a 60-second run

```bash
cd examples/quick-demo
npx skills add ccLuckysun/justplan
```

In an Agent window with `justplan` available, run these prompts in order:

1. `Use justplan-init to plan this task`. You should see a three-phase tree with `[ ]` steps in `plans/PLAN.md`.
2. `Use justplan-run to run step 1.1`. The step runs from `plans/specs/1.1.md`, records evidence in `plans/PROGRESS.md`, and stops at `[?]`.
3. Inspect the evidence and enter `Approve 1.1`. The step becomes `[x]`, the resume queue points to `1.2`, and a new window can pick up the same state.
4. Run `git status`. It should print `nothing to commit, working tree clean`; the local `plans/` directory is isolated by `.git/info/exclude` when that rule is present.

Expected artifacts are `plans/PLAN.md`, `plans/01-run/PLAN.md`, `plans/PROGRESS.md`, and the single-step spec at `plans/specs/1.1.md`.
