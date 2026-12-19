---
name: justplan-phase
description: Expand a given step at any depth into an executable sub-plan, or re-split an existing subtree. Fill in requirements while splitting, and check acceptance coverage, existing results, and dependency changes.
---

# justplan-phase

## Decide the split boundary

First confirm the target ID is still in the active tree, and check the requirements along the path, the existing subtree, the deprecation records, and related dependencies. Write no files before the approach is confirmed.

- Ask directly about small gaps. Only suggest justplan-discuss when the scope is still very open-ended and the user also wants to explore first.
- Split by separately deliverable results or human/AI handoffs. If the only child would just restate the goal, state the owner and acceptance condition at the current level instead.
- Give every step a short goal and a visible acceptance criterion. A human review notes its material and scope; dependencies distinguish `output ready` from `accepted`.
- Check which leaves cover each phase criterion. An overall result that no single item can prove becomes the last leaf, with dependencies.

```markdown
# 4 Service integration

- [ ] **4.1** `[AI]` Verify data sync — **Acceptance**: samples match on both ends
- [ ] **4.2** `[Human]` Check alerts — **Acceptance**: on-call received the test notification
- [ ] **4.3** `[AI]` Verify 24h overall stability — **Acceptance**: report shows no interruption
  - **Depends on**: `4.1`, `4.2` accepted
```

## Numbering and re-splitting

- Create `./<NN-short-name>/PLAN.md` beside the owning plan. NN is the target's last segment zero-padded to two digits. An existing sub-directory keeps its original path.
- Any level can be expanded repeatedly. Under `1` create `1.1`, `1.2`, etc.; under `1.2` create `1.2.1`, etc. A sub-plan may also keep phases to expand later.
- Reordering within a milestone keeps IDs; a new number must be greater than the maximum of all active and deprecated numbers at the same level. If `2.4` is deprecated and is the maximum, the next is `2.5`.
- When re-splitting, explain which results stay valid, which are replaced, and how dependencies and acceptance change. Check references outside the subtree and leave no active dependency pointing to a deprecated item.
- On a reopen or substantive change, also recheck downstream dependent leaves, including integration verification. Reopen `[?]` or `[x]` leaves whose evidence is now invalid only after the user confirms.
- If all children pass but the user rejects the overall result, add a specific `[!]` rework or acceptance leaf after confirmation, keeping the valid accepted items.
- Never expand the resume queue. If the split would change a target in the queue, end or cancel the original queue first.

## Write after confirmation

Show the planned paths, steps, and parent-row change. After the user confirms, write in this order and do not execute business tasks.

1. Write the newly confirmed details into `## Confirmed Requirements` of `plans/specs/<ID>.md` and link relatively. Write only the increment; do not copy ancestor requirements.
   Write `## Reference Context` only when you have facts, with source and date for time-sensitive information. Put blocking questions under `## Open Questions`; a short question can go in the step's `Note`.
2. Write the sub-plan first, with new leaves `[ ]` by default. Remove deprecated items from the active area; old files, specs, and review material stay in place. A deprecated parent covers its descendants.
   Record one line per item at the end of the owning plan, omitting the parts that do not apply (no replacement or no path).

   ```markdown
   ## Deprecated
   - ~~**2.4**~~ → `2.5` (was: `./04-old-plan/PLAN.md`)
   ```

3. Update the parent row: remove the owner tag, add `→ ./<NN-short-name>/PLAN.md`, keep the acceptance summary and the spec link. Check the ID, the pointer, and the rollup result.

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
