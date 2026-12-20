# quick-demo

一个可直接浏览的最小 `justplan` 样例。它把安装、计划、执行、人工验收和 Git 状态检查串成一条可复现路径。

## 中文：60 秒跑通

从仓库根目录复制到一次性临时副本，再初始化这个副本自己的 Git 仓库。这样不会改动当前仓库，也不会把当前仓库的 Git 状态混进演示：

```bash
tmp_dir="$(mktemp -d)"
cp -R examples/quick-demo "$tmp_dir/quick-demo"
cd "$tmp_dir/quick-demo"
git init
git add .
git commit -m "init"
npx skills add ccLuckysun/justplan
```

样例文件已经包含一次实测后的初始状态。不要重新执行初始化或再次运行 `1.1`，先确认 `plans/01-run/PLAN.md` 中的 `1.1` 已停在 `[?]`，并在 `plans/PROGRESS.md` 中看到证据 `printf "hello from quick-demo"` 的实测输出 `hello from quick-demo`。

依次在支持 `justplan` 的 Agent 窗口中执行：

1. 查看根 `plans/PLAN.md`、`plans/01-run/PLAN.md` 和 `plans/PROGRESS.md`，确认 `1.1` 的证据和 `[?]` 停靠状态。
2. 直接回复 `验收通过 1.1`（英文宿主也可回复 `Approve 1.1`）。预期 `1.1` 变为 `[x]`，续跑队列指向 `1.2`。
3. 需要继续时输入 `用 justplan-run 继续执行 1.2`，预期重放 `printf "hello from quick-demo"` 并保留可核对的证据。
4. 运行 `git status`。由于准备命令把示例 `plans/` 一起提交到了临时仓库，验收后的计划状态变化会显示为预期的已追踪文件修改，不应把它当作失败。要演示本地 Git 隔离，请在另一个一次性项目中，经明确确认后让 `justplan-init` 配置 `.git/info/exclude`，再创建新的 `plans/`。

每一步对应的预期文件如下：

| 步骤 | 预期产物 |
| --- | --- |
| 准备副本 | 临时仓库中的初始提交，包含 `plans/` 样例文件 |
| 初始状态 | `plans/01-run/PLAN.md` 中的 `1.1` 为 `[?]`，`plans/PROGRESS.md` 含实测输出 |
| 人工验收 | `1.1` 的 `[?] → [x]` 记录和指向 `1.2` 的下一步队列 |
| 继续执行 | `1.2` 的重放命令与新增证据 |

## English: a 60-second run

Copy the example into a disposable temporary directory, then initialize that copy as its own Git repository. This keeps the current checkout and its Git state out of the demo:

```bash
tmp_dir="$(mktemp -d)"
cp -R examples/quick-demo "$tmp_dir/quick-demo"
cd "$tmp_dir/quick-demo"
git init
git add .
git commit -m "init"
npx skills add ccLuckysun/justplan
```

The sample files already contain a measured starting state. Do not initialize the plan again or rerun `1.1` first. Open `plans/01-run/PLAN.md` and confirm that `1.1` is paused at `[?]`, then open `plans/PROGRESS.md` and verify the evidence `printf "hello from quick-demo"` with the observed output `hello from quick-demo`.

In an Agent window with `justplan` available, run these steps in order:

1. Read `plans/PLAN.md`, `plans/01-run/PLAN.md`, and `plans/PROGRESS.md` to confirm the evidence and the `[?]` pause for `1.1`.
2. Reply directly with `Approve 1.1` (Chinese hosts can use `验收通过 1.1`). The step should become `[x]`, and the resume queue should point to `1.2`.
3. To continue, enter `Use justplan-run to continue 1.2`. The command should replay `printf "hello from quick-demo"` and retain checkable evidence.
4. Run `git status`. Because the preparation commands commit the sample `plans/` directory, the accepted plan state is expected to appear as tracked-file changes. To demonstrate local Git isolation, use a separate disposable project, explicitly confirm the local isolation, and let `justplan-init` configure `.git/info/exclude` before creating new `plans/` files.

Expected artifacts are the initial committed sample files, the `[?]` evidence in `plans/PROGRESS.md`, the accepted `[x]` state for `1.1`, the resume queue pointing to `1.2`, and the replay evidence from `1.2`.
