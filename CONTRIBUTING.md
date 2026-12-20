# Contributing to justplan

Thank you for helping make plan-first AI work easier to inspect and accept. Contributions should keep the workflow small, explicit, and usable in both supported languages.

## Ways to contribute

### Report a bug

Open a GitHub issue with:

- the host and version you used, such as Claude Code, Codex, Cursor, or Antigravity
- the justplan version or commit
- the exact command or Agent prompt
- the smallest relevant plan snippet, expected behavior, actual behavior, and any safe logs

Remove secrets and private project details before posting. Use [SECURITY.md](./SECURITY.md) and a private channel for security-sensitive reports.

### Propose a feature

Open an issue first when the change affects plan syntax, acceptance authority, Git isolation, or installer behavior. Describe the user problem, the smallest useful behavior, compatibility impact, and how a user would verify it. A pull request is welcome after the scope is clear.

### Share a case study

Use the issue tracker or a pull request to share a **Showcase**. Include the project type, the old pain point, the plan shape, the acceptance checkpoints, and measurable results. Do not include proprietary code, credentials, or confidential plans.

## Repository and bilingual rules

- `skills/` is the Chinese edition and `skills-en/` is the English edition. Both must contain the same five skill directories and the same behavior.
- When changing a `SKILL.md`, update its counterpart in the same pull request. Keep identifiers, state transitions, acceptance gates, safety rules, and file paths aligned. Natural language examples may differ so each language reads clearly.
- Keep README, quick-demo references, installation commands, and safety claims synchronized across `README.md` and `README.en.md`.
- Add user-facing behavior changes to `CHANGELOG.md`. Keep security model changes reflected in `SECURITY.md`.
- Do not commit generated `plans/` process files or secrets. The tracked `examples/quick-demo/plans/` directory is a reproducible sample and is intentionally committed. The normal workflow keeps generated `plans/` in the local Git exclude file.

## Local checks before opening a pull request

Run the checks that apply to your change from the repository root:

```bash
# Validate the Claude Code plugin manifest and skill layout
claude plugin validate . --strict

# Preview both language installations without modifying a target
./install.sh --agent agents --lang zh --dry-run
./install.sh --agent agents --lang en --dry-run

# Catch whitespace errors and inspect the changed files
git diff --check
git status --short
```

For README or Markdown changes, also check every relative link and image path in both language files. The demo asset is `./assets/demo.gif` and the reproducible example is `./examples/quick-demo/`. A local Markdown renderer and Markdown link checks are useful when available.

## Pull request checklist

- [ ] The change explains the user-visible behavior and keeps the smallest useful scope.
- [ ] Chinese and English skill or README changes are synchronized.
- [ ] `claude plugin validate . --strict` passes, when plugin or skill files are affected.
- [ ] Both `install.sh --dry-run` checks pass, when installation or skill files are affected.
- [ ] `git diff --check` passes and no secrets or generated local `plans/` files are included (`examples/quick-demo/plans/` is the intentional sample exception).
- [ ] Documentation and changelog updates are included when behavior changes.

Use a focused commit message and explain any compatibility decision in the pull request description. Maintainers may ask for a small reproducible example or an acceptance-evidence update before merging.
