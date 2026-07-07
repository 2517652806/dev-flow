---
name: dev-flow-status
description: "dev-flow 流水线辅助：查看 in-progress feature 列表 / 进度 / 切换 CURRENT 指针。三动作合一：args 为空 → 列所有 feature 标 CURRENT；args 是 <NNN> → 看该 feature 详细进度；args 是 'switch <NNN>' → 切换 CURRENT 指针到 NNN。Use when asked to '看进度'、'/dev-flow-status'、'列 in-progress feature'、'切换当前 feature'。"
---

# dev-flow-status — 状态查看 / 切换

辅助 skill，三动作合一。**纯只读 + 一行写入（切换时）**，无产物、无闸门。

## 何时启动

- 想看当前在哪个 feature 上
- 多个 feature 并行，想切换 CURRENT 指针
- 查某个 feature 走到了哪一步
- 想看历史 ship 过的 feature
- 想搜历史 feature
- `/dev-flow-status` / `/dev-flow-status <NNN>` / `/dev-flow-status switch <NNN>` / `/dev-flow-status archived` / `/dev-flow-status search <kw>`

## Step 0 — 启动时必做

1. **解析 args**：
   - 空 → 列模式
   - 第一个 token 是 `switch` → 切换模式（接下来取 `<NNN>`）
   - 第一个 token 是 `archived` → 归档列表模式
   - 第一个 token 是 `search` → 搜归档模式（接下来取 `<keyword>`）
   - 否则 → 详情模式（第一个 token 作为 `<NNN>`，先在活目录查，没找到再去 `.archive/` 里找）
2. **基础检查**：`.claude/specs/` 必须存在；不存在 → 提示"项目还没用 dev-flow，跑 `/dev-flow-specify <需求>` 开始"

## 列模式（args 空）

**只扫 `.claude/specs/` 顶层的 `<NNN-*>` 目录，不进 `.archive/`**（归档的 feature 用 `archived` 子模式看）。

**识别 quick feature**：目录名形如 `<NNN>-q-<slug>` 的标记为 quick；`.state/quick-completed` 存在 = 已完成。列模式输出时用 ⚡ 图标区分：

```
Feature                          Spec  Plan  Tasks  Impl  Verify  备注
------------------------------------------------------------------------
003-fix-rebate-calc              ✅    ✅    ✅     ✅    ✅      ship-ready，待 /ship
005-user-export-excel ← CURRENT  ✅    ✅    ⏳     ⏳    ⏳      tasks 阶段
007-q-fix-null-check ⚡          —     —     —      ✅    —      quick 已完成
008-q-update-deps ⚡             —     —     —      ⏳    —      quick 进行中
```

quick 行的 spec/plan/tasks/verify 列固定显示 `—`（不适用），只显示 implement 状态。

对每个常规活 feature：

1. 读 `.state/` 检查闸门状态：
   - gate-1-approved 存在 → ✅ spec
   - gate-2-approved 存在 → ✅ plan
   - tasks.md 存在 + 内部所有任务 completed → ✅ implement done
   - gate-3-approved 存在 → ✅ verify (ship-ready)
2. 读 `.claude/specs/CURRENT` → 标出当前指针

输出格式：

```
.claude/specs/ 现状

CURRENT → 005-user-export-excel

Feature                          Spec  Plan  Tasks  Impl  Verify  备注
------------------------------------------------------------------------
003-fix-rebate-calc              ✅    ✅    ✅     ✅    ✅      ship-ready，待 /ship
004-add-billboard-config         ✅    ✅    ✅     ⏳    ⏳      implement 中
005-user-export-excel  ← CURRENT ✅    ✅    ⏳     ⏳    ⏳      tasks 阶段
006-legal-template-tweak         ✅    ⏳    ⏳     ⏳    ⏳      plan 阶段

也存在：
- ✅ constitution-backend.md  距上次扫描 5 天
- 🟡 constitution-frontend.md  距上次扫描 120 天 — 建议 `/dev-flow-constitution refresh-evidence`
```

**并行 worktree 提醒**：本视图只扫**当前工作目录**的 `.claude/specs/`。在独立 worktree 里并行开发的 feature（分支 `dev-flow/*`），specs 在各自 worktree 目录内、这里看不到。追加一段列出它们：

```bash
bash .claude/skills/dev-flow/scripts/worktree.sh list
```

有输出时在表格下方加「并行 worktree：」段，提示「进去看详情：`cd <路径> && /dev-flow-status`」。无输出 / 不在 git 仓库时静默跳过。

宪章一行通过 `bash .claude/skills/dev-flow/scripts/state.sh constitution-status <mode>` 生成（backend / frontend 各跑一次）。分档：
- ✅ ≤ 90 天
- 🟡 91-180 天
- 🔴 > 180 天 — 强烈建议跑 `refresh-evidence`
- ⚪ rules 在但 evidence 缺 / 无 last-scan 字段

## 详情模式（args 是 NNN）

读 `.claude/specs/<NNN-*>/`（前缀匹配 NNN），输出：

```
Feature: 005-user-export-excel

产物清单：
  spec.md           [exists, 2026-05-10, 8 章节]
  plan.md           [exists, 2026-05-11, 含 21 条 🔒 合规表]
  tasks.md          [exists, 2026-05-12, 7 任务（3 completed / 4 pending）]
  verify.md         [不存在]
  <!-- 旧版有 tdd-log.md / debug-log.md，已合并进 tasks.md，不再单独列 -->

闸门状态：
  gate-1-approved   [✅ 2026-05-10 by zy]
  gate-2-approved   [✅ 2026-05-11 by zy]
  gate-3-approved   [❌ 未通过]

任务进度（来自 tasks.md）：
  T001 ✅ completed — 后端 schema + entity
  T002 ✅ completed — XxxService 单测
  T003 ✅ completed — XxxController endpoint
  T004 ⏳ in_progress — 前端 API 类型
  T005 ⏳ pending — 前端 ExportButton 组件
  T006 ⏳ pending — 前端路由 + 权限
  T007 ⏳ pending — 联调 + 手工 QA

CURRENT 指针：是
当前阶段（推断）：implement 进行中
下一步建议：`/dev-flow-implement` 继续未完成的任务
```

## 归档列表模式（args 是 `archived`）

```bash
bash .claude/skills/dev-flow/scripts/state.sh list-archived
```

按 ship 日期倒序输出。再 `cat .claude/specs/.archive/INDEX.md` 给用户看一份带"目标 / 涉及文件 / PR"的表格。

## 搜归档模式（args 是 `search <keyword>`）

```bash
bash .claude/skills/dev-flow/scripts/state.sh search-archive "<keyword>"
```

直接 print stdout 给用户。

## 切换模式（args 是 `switch <NNN>`）

1. 验证目标 `<NNN-*>` 目录存在
2. 写 `.claude/specs/CURRENT` 内容 = `<NNN-feature-name>`（完整名）
3. 输出：

```
✅ CURRENT 指针已切换：003-fix-rebate-calc → 005-user-export-excel

下一步：跑 `/dev-flow-status 005` 查看详情，或 `/dev-flow-<phase>` 继续工作
```

## 退出动作

- 列模式 / 详情模式 → 纯只读，无 side effect
- 切换模式 → 只写 CURRENT 文件，无闸门 / 无状态写入
- 完成后不调任何下一 skill

## 实现细节

- 闸门 0 文件命名 `gate-0-<mode>-approved` 而非 `gate-0-approved`（一份宪章 / mode），列模式时显示是否有 backend / frontend 宪章
- 任务进度从 tasks.md 文本解析（Glob 各任务的 ✅/⏳ 标记或元数据）
- "推断阶段"按以下优先级：
  - verify.md 存在 + gate-3-approved → "ship-ready"
  - tasks.md 所有任务 completed 但无 verify.md → "等 verify"
  - tasks.md 有任务 in_progress → "implement 进行中"
  - tasks.md 存在但没任务进 progress → "implement 未开始"
  - plan.md 存在 + gate-2-approved 但无 tasks.md → "等 tasks"
  - spec.md 存在 + gate-1-approved 但无 plan.md → "等 plan"
  - 否则 → "spec 阶段"

## 禁忌

- ❌ 改任何产物（spec.md / plan.md / tasks.md / verify.md）
- ❌ 写状态文件（gate-*-approved）
- ❌ 自动调下一 skill
- ❌ 询问用户问题（除非 args 模糊，例如 switch 没带 NNN 时问"切换到哪个？"）
