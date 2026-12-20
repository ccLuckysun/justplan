# Changelog

All notable changes to justplan are documented here. This project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and uses [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-20

The first formal release of justplan.

### Added

- Five core skills for planning, discussion, recursive phase splitting, execution and resume, and read-only evidence checks.
- Chinese and English skill editions with aligned behavior and host-specific installation paths.
- Tiered acceptance states, `[?]` evidence, independent review options, and anti-self-review gates that prevent an Agent from accepting its own work without the configured review path.
- A cross-window resume queue stored in local Markdown plans.
- Git-local isolation through `.git/info/exclude`, keeping process files out of normal commits.
- Claude Code plugin and marketplace manifests, plus `skills.sh` compatibility through the standard `SKILL.md` layout.
- A reproducible quick-demo example, terminal demo asset, bilingual README, installation guidance, contribution rules, and security boundaries.

[1.0.0]: https://github.com/ccLuckysun/justplan/releases/tag/v1.0.0
