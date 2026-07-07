# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

This repo is a **collection of Claude Code skills** — not application code. Each top-level directory is either a single skill (containing `SKILL.md`) or a bundle of related skills. There is no build, test, lint, or package manager: edits are to markdown files that Claude Code loads as skill definitions.

The repo contains the **dev-flow** family — a spec-driven development pipeline (9 skills covering Phase 0–7 plus `/dev-flow-quick` lightweight path and `/dev-flow-status` helper). Workflow optionally consumes the GitNexus MCP (impact / detect_changes / query / context / rename) via project-level `.claude/settings.json`; no file-path coupling to any GitNexus installation lives in this repo.

## dev-flow architecture

dev-flow is the heart of the repo. It is a **layered pipeline** for going from a one-line requirement to verified code. Understanding it requires reading multiple files:

- `dev-flow/README.md` — overview, umbrella-vs-segmented modes, hook behavior comparison
- `dev-flow/ARCHITECTURE.md` — 4-layer architecture diagram (self skills → superpowers methodology → gstack execution → MCP/native tools)
- `dev-flow/CAPABILITY_MATRIX.md` — third-party dependencies and degradation behavior
- `dev-flow/SKILL.md` — the umbrella `/dev-flow` skill

### Critical structural facts

1. **`dev-flow/` is both a shared-resource directory AND an umbrella skill.** Templates (`templates/`), mode guides (`modes/`), and the optional gate-enforcement hook (`hooks/`) are referenced by absolute path from the seven phase skills:
   ```
   .claude/skills/dev-flow/templates/spec.md
   .claude/skills/dev-flow/modes/backend.md
   .claude/skills/dev-flow/hooks/gate-enforcement.example.sh
   ```
   When editing templates or modes, every phase skill that references them is implicitly affected.

2. **Two execution modes, same artifacts.** Umbrella mode (`/dev-flow`) chains all phases in one session via `Skill()` calls. Segmented mode (`/dev-flow-specify` → `/dev-flow-plan` → ...) runs each phase in its own session. **Both produce identical `.claude/specs/<NNN-feature-name>/` artifacts** — the umbrella skill must not diverge.

3. **Gates ⓪/①/②/③ are advisory in umbrella mode, real in segmented mode.** The "real gate" is the session boundary, not a hook. The optional `gate-enforcement.example.sh` PreToolUse hook checks gate-N-approved state files at commit time but is largely no-op in umbrella mode (umbrella writes state files in sync with commits). TDD-order hook checks work in both modes.

4. **State management lives in two files**:
   - `.claude/specs/CURRENT` — single-line pointer to current in-progress feature ID
   - `.claude/specs/<NNN>/.state/gate-N-approved` — gate-passage markers

### Phase skill ↔ template/methodology mapping

| Skill | Phase | Template | Superpowers dependency |
|---|---|---|---|
| dev-flow-constitution | 0 | `constitution-{backend,frontend,evidence}.md` | — |
| dev-flow-specify | 1 | `spec.md` | `brainstorming` |
| dev-flow-plan | 2 | `plan.md` | `writing-plans`, optional `/codex` |
| dev-flow-tasks | 3 | `tasks.md` | — (deterministic derivation) |
| dev-flow-implement | 4–6 | — | `test-driven-development`, `subagent-driven-development`, `executing-plans`, `systematic-debugging` |
| dev-flow-verify | 7 | — | `verification-before-completion` |
| dev-flow-status | aux | — | — |

When changing a phase skill, check `ARCHITECTURE.md` figure 1 to see which methodology + gstack skills it composes — those are real runtime contracts.

## Editing conventions

- **Skill frontmatter `description:` is load-bearing.** Claude Code matches user requests against it. When renaming or restructuring a skill, update the description to keep trigger phrases discoverable.
- **`SKILL.md` files are primarily zh-CN.** Preserve the existing language of each file when editing.
- **Cross-skill references use absolute `.claude/skills/...` paths** as they will be resolved at the user's project root, not this repo. Do not rewrite them to relative paths.
- **GitNexus MCP usage is by tool name only** (`gitnexus_impact` etc.), never as a file-path import. The previous `gitnexus/` subdirectory was a teaching skill bundle and has been removed — dev-flow does not depend on it.
