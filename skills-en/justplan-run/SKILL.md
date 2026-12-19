---
name: justplan-run
description: Execute a leaf, subtree, or contiguous range at any level, pause at manual steps, and resume across windows. Directly handle acceptance or rejection of the current or historical pending-acceptance steps the user specifies.
---

# justplan-run

When the user only asks to accept or reject, handle the specified leaves directly; do not start tasks or advance the queue. Execution requests follow the flow below.

## Decide the authorized scope

- A single ID that is a leaf executes just that step. If it is a container, read the sub-plan first and walk that subtree's active leaves depth-first in document order, at any depth.
- `2.1-2.3` includes both endpoints and takes the contiguous range under the same parent in document order; containers expand by the rule above. Stop and explain on cross-parent, reversed, missing, or deprecated IDs.
- Stop at a phase with neither tag nor pointer; do not guess the owner. Suggest justplan-phase to expand it, and justplan-discuss first when the scope is unclear.
- Skip `[x]` and `[?]` when executing; do not redo them. If nothing is left to execute, just state the result and the IDs still pending acceptance.
- Executing a single leaf directly resumes from its own `[~]` and `Note`; do not write a queue.
- For multiple steps, a subtree, or a range, write the ordered list of leaves to execute at the end of the root `plans/PLAN.md` before the first business side effect. Only justplan-run maintains this line.

```markdown
> Resume queue: 2.1, 2.2, 2.3 | Current: 2.2
```

The list fixes the executable IDs, their order, and the endpoint. It points at the first item at the start, and the current ID is updated before each step. Keep it while paused, waiting, or blocked; delete the line when execution finishes or is cancelled.
Never add a leaf created mid-run to the queue. If an existing queue conflicts with the new request, confirm how to handle it first; never silently overwrite.

## Continue in a new window

Re-read the root plan and the resume queue, follow the pointer to the current step, and check `Note`, `Verification`, dependencies, and specs. Continue only from the current item per the original list; do not re-select from the range.
Without a queue, resume only a single unambiguously identified leaf. If the target is unclear, the queue is stale, or a leaf in the list was replaced, ask the user to clarify the scope first.

- Before each step, look at the actual files and intermediate artifacts, and in a Git project also check `git status`. Even if the leaf is still `[ ]`, check whether partial results already exist, to avoid duplicate work.
- If a `[~]` leaf is already done, verify it directly; otherwise continue from the verified position. When a manual step is unfinished, only prompt the remaining actions.
- For `[!]`, explain the blocker first. Move to `[~]` only if the user explicitly asks to retry and the prerequisites hold; if the approach must change, resolve the problem or re-split first.

## Execute and verify

1. Check this step's and its ancestors' requirements and dependencies. If `## Open Questions` or the note still holds a blocking question, or a dependency is unmet, stop and explain; never go past the current item.
   `output ready` requires the prerequisite to be `[?]` or `[x]` with the artifact actually in place. `accepted` requires the prerequisite to be `[x]`.
2. Before starting, resuming, or retrying, write or verify this leaf's `[~]` and a short note, and read back to confirm the queue and on-disk status before producing business side effects.
   Releases, production changes, credential changes, and destructive operations require the user's explicit approval first.
3. `[AI]` does only the current leaf. `[Human]` states what is awaited, shows the material, the steps, and the completion criteria, then pauses; do not do it for the user.
   The user saying "done" only triggers verification and never counts as acceptance.
4. Verify item by item; mark `[?]` when evidence is sufficient and write the evidence or a repo-root-relative path in `Verification`. Clear stale notes and continue only within the authorized scope.
   A pause that can still resume on the original path keeps `[~]`. Mark `[!]` and stop when it failed or needs a fix or a decision to continue.
5. `Note` states the current state, blockers, and next step in short sentences. On rework, still-valid partial `Verification` can stay.

## Delegate a single AI leaf

An independent external executor may only start `[ ]` `[AI]` leaves. A sub-agent spawned by this run only executes the specified AI leaf the main agent has already marked `[~]`.

- Attach a complete brief with every dispatch: the unique ID, goal, ancestor constraints, applicable specs, dependency check results, acceptance criteria, and delivery format.
- State explicitly that all of `plans/` is read-only and plan files must not be modified. Stop immediately at a manual step or an unresolved blocker, and return the actual deliverables, evidence, and unfinished items.
- When an independent worktree or clone cannot see the local plans, attach a read-only snapshot of the plans and specs. Stop if the material is insufficient. The main agent verifies and is responsible for writing back.

## Present and accept

- Before asking for a manual confirmation or acceptance, show the deliverables, code or doc links, excerpts, diffs, or viewable pages that match the review scope.
- Only when it cannot be viewed directly and human review is genuinely needed, build an intermediate preview in `plans/reviews/<ID>/`. A preview does not affect entering `[?]`.
- Current and historical `[?]` leaves can both be handled singly or in batch by explicit ID. `[?] → [x]` only on the user's explicit approval; on rejection `[?] → [!]` with the problem and next step recorded.
- Change only the items the user specified. Ask if the target is unclear; never read a bare "ok" as both manual completion and acceptance.
- On a reopen or substantive change, recheck the leaves that depend on it and downstream integration verification. Reopen affected leaves whose old evidence is invalid only after the user confirms.
- If all children pass but the user still reports an overall defect, add a specific `[!]` rework or acceptance leaf to the sub-plan after confirmation. A new number is greater than every active and deprecated number at the same level.
- In the reply, give the actual result and the related evidence. If a decision is needed, state the problem clearly; when finished, wrap up directly.

## Core Conventions

- `plans/PROGRESS.md` is for navigation only. Always read the root `plans/PLAN.md`, every ancestor along the way, and the plan that owns the target; they are authoritative for scope, status, and notes.
- Read the linked `plans/specs/<ID>.md` at every level. Only `## Confirmed Requirements` is binding; child levels inherit ancestor requirements. Stop and reconcile on a broken link or conflict.
- Root and sub-plans follow the same rules. Leaves are tagged `[AI]` or `[Human]`; containers are tagged `→ ./<NN-short-name>/PLAN.md`; an owner tag and a pointer never coexist.
- An item with neither tag nor pointer is an unexpanded phase, `[ ]` by default, not directly executable. Deprecated items and their descendants, and archives, are skipped in traversal.
- A leaf has five states: `[ ]` to do, `[~]` in progress or paused and resumable, `[?]` evidence sufficient and pending acceptance, `[x]` accepted, `[!]` blocked, failed, or rejected.
- Only the user's explicit acceptance marks a leaf `[x]`. A container rolls up non-empty active children only; an empty sub-plan or a broken link is a structural error.
- Evaluate bottom-up in order: any `[!]` → `[!]`; all `[x]` → `[x]`; all `[ ]` → `[ ]`; otherwise `[~]`.
- External executors and sub-agents treat all of `plans/` as read-only. The main agent rechecks external changes before writing and stops on a conflict instead of overwriting.
- On a status change, write the leaf first, then update ancestors level by level. Rewrite an ancestor plan only when its rollup status or the root resume queue changes.
- After creating or modifying any `PLAN.md`, refresh `plans/PROGRESS.md` last. In read-only work, never backfill a missing or stale overview.
- Under `# Progress Overview`, `- **Current**:` lists the queue stop point and `[~]` leaves, `- **Pending acceptance**:` lists `[?]` leaves, `- **Blocked**:` lists `[!]` leaves.
- Dedupe within a group and list full IDs, short titles, and any needed note. Omit empty groups. If all three groups are empty, write `- **Status**: Not started`; if everything is accepted, write `- **Status**: All accepted`.
- `## Progress Tree` walks depth-first in document order, indenting two spaces per level, as `- [status] **ID** [owner] Short title [→ ./<NN-short-name>/PLAN.md]`.
