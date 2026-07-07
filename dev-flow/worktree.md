# dev-flow worktree 并行开发

让**多个需求各自在独立的 git worktree 里并行开发**——独立分支 + 独立工作目录，代码改动互不干扰，可以同时跑测试、同时开多个 Claude 会话。

这是**可选**的：启动工作流（`/dev-flow-specify` / `/dev-flow` / `/dev-flow-quick`）时会用 `AskUserQuestion` 问一次「在哪开发」，用户选「当前工作区」就是老行为，选「独立 worktree」才走本文档的并行路径。

## 约定

| 项 | 值 |
|---|---|
| 分支名 | `dev-flow/<NNN-feature-name>` |
| worktree 路径 | `<repo 同级>/<repo>.worktrees/<NNN-feature-name>/` |
| base 分支 | 启动时当前所在分支（通常 `main`/`master`）的 HEAD |
| 封装脚本 | `.claude/skills/dev-flow/scripts/worktree.sh` |

worktree 放在**仓库同级的兄弟目录**（不是仓库内），好处：不污染主仓库、不会被 git 追踪、不会出现 worktree 嵌套 worktree 的诡异问题。

## 启动时的决策流程

任一入口 skill 在「分配 Feature ID / 建目录」**之前**插入：

```bash
# 1) 环境自检
eval "$(bash .claude/skills/dev-flow/scripts/worktree.sh check | sed 's/^/WT_/')"
#    得到 WT_git / WT_in_worktree / WT_toplevel / WT_worktrees_root / WT_dirty
```

- `WT_git=no`（不在 git 仓库）→ **不问**，直接当前工作区顺序开发（worktree 不可用）
- `WT_in_worktree=yes`（已在某 worktree 内）→ **不问**，直接当前工作区开发（不套娃）
- 否则 → 用 `AskUserQuestion` 问：

```python
AskUserQuestion(questions=[{
  "question": "这个 feature 在哪开发？独立 worktree 可与主工作区/其它 feature 并行，互不干扰。",
  "header": "开发位置",
  "multiSelect": False,
  "options": [
    {"label": "独立 worktree（并行）",
     "description": "新建分支 dev-flow/<NNN-name> + 独立工作目录，可同时开发多个需求"},
    {"label": "当前工作区",
     "description": "在当前分支/目录顺序开发（原行为）"}
  ]
}])
```

### 选「当前工作区」

维持原行为：直接在当前目录 `mkdir .claude/specs/<NNN>/...`，不碰 worktree。

### 选「独立 worktree」

```bash
# 2) 并行安全地取号（综合 specs + .archive + 所有 dev-flow/* 分支，防并行撞号）
NNN=$(bash .claude/skills/dev-flow/scripts/worktree.sh next-nnn)
# 3) LLM 从需求抽 kebab-case slug；quick 模式 slug 前加 q-
NAME="${NNN}-<slug>"
# 4) 建分支 + worktree（stdout 只输出 worktree 绝对路径）
WT=$(bash .claude/skills/dev-flow/scripts/worktree.sh create "$NAME")
```

拿到 `$WT` 后，**后续所有产物与代码改动都发生在 `$WT` 里**：

```bash
mkdir -p "$WT/.claude/specs/$NAME/.state"
echo "$NAME" > "$WT/.claude/specs/CURRENT"
# spec.md / plan.md / ... 全写到 $WT/.claude/specs/$NAME/ 下
```

> **为什么先建 worktree 再建 specs 目录**：worktree 从当前 HEAD 切出，只带**已提交**内容。若先在主仓库建了未提交的 `specs/<NNN>/` 再开 worktree，新目录不会跟过去。所以顺序必须是「先 `next-nnn` 取号 → `create` → 在 worktree 内建目录写文件」。

## 两种模式下的并行语义

### 分段模式（`/dev-flow-specify` → plan → …）——真并行

每个 phase 是独立会话。选了 worktree 后，`specify` 把 spec.md 写进 `$WT`，退出时提示：

```
✅ spec.md 已写入 worktree：<WT>
   分支：dev-flow/<NNN-name>

下一步（在 worktree 里继续，可与主工作区并行）：
   cd <WT> && claude
   然后 /dev-flow-plan
```

用户在**新终端** `cd <WT>` 开一个新 Claude 会话跑后续阶段。主终端可以同时开另一个 feature——这才是真正的多需求并行。

后续 phase skill（plan/tasks/implement/verify）**无需改动**：它们在 worktree 目录里运行时，`.claude/specs/CURRENT` 和产物结构与主仓库完全一致，天然隔离。

### umbrella 模式（`/dev-flow`）——单会话跑完

一次会话跑完 Phase 0~7。选了 worktree 后，umbrella 在 Step 0 就 `cd "$WT"` 切入，之后所有 phase skill 都在这个 cwd 内运行——它们各自的 `worktree.sh check` 会看到 `in_worktree=yes`，**自动跳过重复询问**。结束时提示产物在 `$WT`、代码在 `dev-flow/<NNN-name>` 分支。**不需要**用户切终端。

## 收尾

feature 做完、PR 合并后清理：

```bash
bash .claude/skills/dev-flow/scripts/worktree.sh list                     # 看还有哪些
bash .claude/skills/dev-flow/scripts/worktree.sh remove <NNN-name> --delete-branch
```

`remove` 只删工作目录（和可选删分支），**不碰** `.claude/specs/<NNN>/` 归档产物——那些已随分支合并进主仓库。

## 边界与注意

- **`.claude/skills/` 必须已提交**：worktree 从 HEAD 切出，若 `.claude/skills/dev-flow/` 未提交进 repo，worktree 里就没有这些脚本。确保 skills 已 commit（或全局安装）后再用 worktree 模式。
- **不在 worktree 里再开 worktree**：`check` 检出 `in_worktree=yes` 时不再提供并行选项。
- **不并行改同一批文件**：worktree 隔离的是工作目录，不解决逻辑冲突。两个 feature 若改同一函数，合并时仍会冲突——这是 git 层面的正常 merge，不是 worktree 的锅。
- **feature 号并行安全**：`next-nnn` 会扫 `dev-flow/*` 分支，所以只要前一个 worktree 已 `create`（分支已存在），后一个取号就不会撞。

## worktree.sh 命令速查

| 命令 | 作用 | stdout |
|---|---|---|
| `check` | 环境自检 | `git=` / `in_worktree=` / `toplevel=` / `worktrees_root=` / `dirty=` |
| `next-nnn` | 并行安全取下一个 NNN | 3 位编号（如 `005`） |
| `path <NAME>` | 计算 worktree 应在路径（不创建） | 绝对路径 |
| `create <NAME> [base]` | 建分支 + worktree | worktree 绝对路径（纯净，可 `$()` 捕获） |
| `list` | 列出所有 `dev-flow/*` worktree | 每行 `分支  路径` |
| `remove <NAME> [--delete-branch]` | 移除 worktree（可选删分支） | — |
