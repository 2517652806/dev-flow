# dev-flow

一套 **Claude Code skills 集合**——以 `dev-flow` 家族为核心的**规格驱动开发流水线**（spec-driven development）：从一句话需求到验证通过的代码，分 Phase 0~7 走完整链路。

## 内容

| 目录 | 说明 |
|---|---|
| `dev-flow/` | 共享资源目录 + umbrella 工作流（`/dev-flow`，一次跑完 Phase 0~7）；含 `templates/`、`modes/`、`hooks/`、`scripts/`、`worktree.md` |
| `dev-flow-constitution/` | Phase 0 — 项目宪章建立 / 修订 |
| `dev-flow-specify/` | Phase 1 — 需求分析（spec.md） |
| `dev-flow-plan/` | Phase 2 — 技术方案（plan.md，含影响面 4 层 + 宪章合规） |
| `dev-flow-tasks/` | Phase 3 — 任务拆解（tasks.md） |
| `dev-flow-implement/` | Phase 4-6 — TDD 实现 + 测试 + 修复循环 |
| `dev-flow-verify/` | Phase 7 — 验收核对 |
| `dev-flow-quick/` | 小改动逃生通道（跳过完整仪式，仍走 TDD + 宪章兜底） |
| `dev-flow-status/` | 辅助：查看进度 / 切换当前 feature |

## 两种执行模式

- **分段模式**（日常推荐）：`/dev-flow-specify` → `/dev-flow-plan` → …，每个 phase 独立会话，**会话边界即闸门**。
- **umbrella 模式**：`/dev-flow <一句话需求>`，一次会话串跑全程；闸门退化为口头确认。

两种模式产出**完全一致**的 `.claude/specs/<NNN-feature-name>/` 产物结构。

## worktree 并行开发（可选）

三个入口（`/dev-flow-specify`、`/dev-flow`、`/dev-flow-quick`）启动时可选择开启独立 git worktree，让**多个需求并行开发**、互不干扰。详见 [`dev-flow/worktree.md`](dev-flow/worktree.md)。

## 安装

把各 skill 目录拷进 Claude Code 的 skills 目录：

```bash
cp -R dev-flow dev-flow-* ~/.claude/skills/
```

之后在项目里用 `/dev-flow-specify <需求>` 起步，或 `/dev-flow <需求>` 一次跑完。

## 文档索引

- `dev-flow/README.md` — 完整概览、umbrella vs 分段对比、hook 行为
- `dev-flow/ARCHITECTURE.md` — 4 层架构图
- `dev-flow/CAPABILITY_MATRIX.md` — 第三方依赖与降级行为
- `dev-flow/worktree.md` — worktree 并行开发
