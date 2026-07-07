# dev-flow — 共享资源目录 + umbrella skill

本目录**既是 dev-flow-* 系列 skill 的共享资源**（templates / modes / hooks），**也注册为一个 umbrella skill**（通过 `SKILL.md`）。

两种用法并存：

- **Umbrella 模式** `/dev-flow <需求>` — 一次会话跑完 Phase 0~7（适合一气呵成 / 验证 hook）
- **分段模式** `/dev-flow-specify` → `/dev-flow-plan` → ... — 每段独立会话（**日常推荐**，会话边界 = 真闸门）

详细对比见下方"完整 vs 分段对比表"。

## 目录内容

```
dev-flow/
├── SKILL.md               # umbrella 工作流（/dev-flow）
├── README.md              # 本文件
├── worktree.md            # 可选：worktree 并行开发（多需求各自独立分支+工作目录）
├── modes/
│   ├── backend.md         # 通用后端栈速查（Spring Boot / NestJS / Django / Gin 等）
│   ├── frontend.md        # 通用前端栈速查（Vue / React / Angular / Svelte 等）
│   └── fullstack.md       # 跨端协调要点
├── templates/
│   ├── spec.md            # Phase 1 产物模板
│   ├── plan.md            # Phase 2 产物模板（含 🔒 100% 覆盖合规表 + 影响面 4 层）
│   ├── tasks.md           # Phase 3 产物模板
│   ├── constitution-backend.md   # 后端宪章 rules 模板
│   ├── constitution-frontend.md  # 前端宪章 rules 模板
│   └── constitution-evidence.md  # 宪章 evidence 模板
├── hooks/
│   └── gate-enforcement.example.sh  # 可选 hook：硬强制闸门状态 + TDD 顺序
├── scripts/
│   ├── commit.sh                    # commit 工具 + 共享格式定义（hook source 同一份解析）
│   ├── state.sh                     # NNN 解析 / in-progress 检测 / 闸门读写 / last-active / 宪章新陈代谢
│   └── worktree.sh                  # worktree 并行：check / next-nnn（并行安全取号）/ create / list / remove
└── playbooks/
    ├── tdd-cycle.md                 # 每 task TDD 红绿重构 + commit 节奏（implement 引用）
    ├── test-and-fix.md              # 智能/全量测试 + 归档 + 修复循环（implement 引用）
    └── frontend-qa.md               # 前端 F1-F6 自动化 QA 完整流程（implement 引用）
```

> **格式单点定义**：所有 dev-flow commit 走 `scripts/commit.sh`（CLI: `dev-flow-commit <type> <NNN> <X> "<title>"`）。
> 修改 commit message 格式只动 `commit.sh` 的 `format_commit_msg` + `parse_commit_msg` 两个函数，hook 通过 `source` 共用解析。

> **状态单点定义**：phase skill 通过 `scripts/state.sh` 解析 NNN、检测 ambiguous resume、读写闸门、记 last-active。
> 子命令：`resolve-nnn` / `list-in-progress` / `detect-ambiguous-resume` / `record-active` / `gate-check` / `gate-write` / `set-current`。
> 长 phase（implement / verify）启动时必跑 `detect-ambiguous-resume`，避免多 feature 并行时跑错。

> **worktree 并行（可选）**：三个入口（`/dev-flow-specify`、`/dev-flow`、`/dev-flow-quick`）在分配 Feature ID 前用 `AskUserQuestion` 问一次「在哪开发」。
> 选「独立 worktree」→ 走 `scripts/worktree.sh` 建 `dev-flow/<NNN-name>` 分支 + `<repo>.worktrees/<NNN-name>/` 独立工作目录，多需求可并行、互不干扰。
> 取号用 `worktree.sh next-nnn`（扫 specs + `.archive` + `dev-flow/*` 分支，**并行安全不撞号**）。完整语义与协调见 `worktree.md`。

## dev-flow-* skill 系列

dev-flow 流水线被拆成多个独立 skill，**每个独立运行**——会话边界即闸门：

| Skill | 阶段 | 何时调用 |
|---|---|---|
| `/dev-flow-constitution [backend\|frontend\|refresh-evidence]` | Phase 0 — 宪章建立 / 修订 | 项目首次跑 dev-flow 流水线时，或宪章过期 |
| `/dev-flow-specify <需求>` | Phase 1 — 需求分析 | 开新 feature |
| `/dev-flow-plan [NNN]` | Phase 2 — 技术方案 | spec.md 通过后 |
| `/dev-flow-tasks [NNN]` | Phase 3 — 任务拆解 | plan.md 通过后 |
| `/dev-flow-implement [NNN]` | Phase 4-6 — 实现 + 测试 + 修复 | tasks.md 就绪后 |
| `/dev-flow-verify [NNN]` | Phase 7 — 验收 | implement 完成后 |
| `/dev-flow-status [NNN\|switch <NNN>]` | 辅助 — 查看进度 / 切换 CURRENT | 任何时候 |
| `/dev-flow-quick <一句话>` | 小改动逃生通道（≤ 3 文件 / ≤ 30 行 / 无 DDL / 无新 API / 无跨端 / 不违反 🔒） | 小到不值得走完整流水线时 |

> **选 quick 还是 full**：先用 5 条门禁自查 —— 任一不满足就走 `/dev-flow-specify` 完整流程，不要硬挤 quick。quick 没有影响面分析 / 长期归档，故只适合"事先确定影响极小"的改动。

## 状态管理

| 文件 | 用途 |
|---|---|
| `.claude/specs/CURRENT` | 一行文本，指向当前 in-progress feature ID（`NNN-feature-name`） |
| `.claude/specs/<NNN-feature-name>/.state/gate-N-approved` | 闸门通过标记，由各 phase skill 写入；hook 可选检查 |
| `.claude/specs/<NNN-feature-name>/.state/last-active` | phase 活动时间戳，smart resume 用 |

## 归档机制

完成 + 合并 + 部署的 feature 用 `state.sh archive <NNN>` 移到 `.claude/specs/.archive/`，产出三种历史制品：

| 文件 | 内容 | 用法 |
|---|---|---|
| `.archive/<NNN-name>-<date>/` | 完整 feature 目录（spec/plan/tasks/verify 等） | `cat .archive/.../spec.md` 翻历史 |
| `.archive/INDEX.md` | 一行一个 ship 过的 feature（目标 / 文件 / PR） | grep 找过往做过啥 |
| `.archive/<NNN-name>-<date>/shipped-meta.json` | 结构化元数据（commit / PR / 任务数 / 涉及文件） | `find .archive -name shipped-meta.json \| jq` retro |

工作流的"历史记忆"通过 3 层机制起作用：

1. **索引（archive 自动维护）**：`INDEX.md` 一行汇总，grep 即可查史
2. **检索（specify 自动调）**：`/dev-flow-specify` 启动时跑 `search-archive <关键词>`，命中即提醒"过去做过相关 feature"
3. **反哺宪章（refresh-evidence 时浮现）**：archive 时往 `constitution-<mode>.evidence.md` 写"Feature 反哺信号"；`refresh-evidence` 时统计高频模式，候选升级为宪章 🔒 / 📋 规则

详见 `dev-flow-status` / `dev-flow-specify` / `dev-flow-constitution` 三个 SKILL.md。

## 共享资源使用方式

各 dev-flow-* SKILL.md 用绝对路径引用本目录的文件：

```
.claude/skills/dev-flow/templates/spec.md
.claude/skills/dev-flow/modes/backend.md
.claude/skills/dev-flow/hooks/gate-enforcement.example.sh
```

## 完整 vs 分段对比表

### 维度对比

| 维度 | Umbrella 模式 `/dev-flow` | 分段模式 `/dev-flow-<phase>` |
|---|---|---|
| 命令数 | 1 个（`/dev-flow <需求>`） | 7 个（按需调） |
| 会话边界 | 全程在 1 个会话内 | 每个 phase 一个会话回合 |
| 闸门 ⓪/①/②/③ | print 摘要 + 等用户回，**advisory** | 同 advisory，但**会话边界天然分隔** |
| 用户跳过闸门难度 | **低**（一句"一路跑完别问"就被顺从） | **较高**（必须主动调下一命令） |
| 中断后续跑 | 关闭会话 → 用 `/dev-flow-status` + 分段 skill 续 | 天然支持，状态文件管理 |
| 跨多天 / 跨多人 | 不友好（要中断再用分段续） | 友好（状态文件作为交接） |
| 总耗时 | 短（无切换开销） | 略长（多次唤起会话） |
| 大 feature 心智负担 | 高（一次性吞下） | 低（每次专注一段） |
| 探索性需求 | 不适合（中间难审） | 适合（每段都能审） |
| HIGH/CRITICAL 风险 | 危险（闸门易被跑过） | 安全（plan 闸门强制人审） |
| 适合演示 / 一气呵成 | ✅ | ❌ |

### Hook 在两种模式下的真实生效差异

启用 `gate-enforcement.example.sh` 后：

| Hook 检查 | Umbrella 模式 | 分段模式 |
|---|---|---|
| **闸门状态文件**（spec/plan/verify 存在但 gate-N-approved 缺失就阻 commit） | **几乎不触发** — umbrella 在每个闸门用户肯定后**立即**写状态文件，紧接着调下一 phase；状态文件总是和 commit 同步到位 | **正常触发** — 用户必须显式过闸门后才会有状态文件；用户跳过闸门直接动代码 → hook 阻 commit |
| **TDD 顺序**（feat/fix commit 必须有前置 test commit） | **正常触发** — TDD 检查只看 commit 顺序，不看状态文件；umbrella 内部 implement 仍按 test→feat 顺序，错了一样拦 | **正常触发** — 同 |

**结论**：

- **闸门 hook 在 umbrella 模式下形同虚设**——因为 umbrella 自己负责按顺序写状态文件，hook 找不到"该有但没有"的状态
- **TDD hook 在两种模式下都生效**——它检测的是 commit 顺序，跟模式无关
- **真闸门**（用户必须主动调下一命令）**只在分段模式存在**

### 验证 hook 是否真的会拦截

启用 hook 后做两个实验：

**实验 1 — 闸门 hook**：

```bash
# 删一个状态文件，模拟"未通过闸门"
rm .claude/specs/005-xxx/.state/gate-2-approved

# 让 Claude 跑：git commit -m "feat(005): T001 ..."
# → hook 应该输出 ❌ 拒绝（plan.md 存在但 gate-2-approved 缺失）
```

**实验 2 — TDD hook**：

```bash
# 故意跳过 test commit 直接 commit 实现
git add src/main/java/.../XxxController.java
# 让 Claude 跑：git commit -m "feat(005): T003 add export endpoint"
# → hook 检查 git log 找 test(005): T003 → 未找到 → ❌ 拒绝
```

应急绕过两个 hook：

```bash
DEV_FLOW_BYPASS=1 git commit -m "..."
```

### 推荐使用场景

| 场景 | 推荐 |
|---|---|
| 日常开发 feature | **分段模式** |
| 小 feature（1-2 个文件 / 1 小时内）+ 你对需求有充分把握 | Umbrella 可选 |
| 演示 / 录视频展示流水线 | Umbrella |
| 验证 hook 行为 / 对比两种模式 | Umbrella + 实验 |
| 多人协作 / 多 feature 并行 | 必须分段（CURRENT 指针 + 状态文件） |
| HIGH/CRITICAL 风险改动 | 必须分段（plan 闸门强制人审） |
| 不确定需求边界 / 探索性 | 必须分段 |

## 能力矩阵（依赖与降级）

完整列表见 [`CAPABILITY_MATRIX.md`](./CAPABILITY_MATRIX.md)——dev-flow 用了哪些第三方 skill（superpowers + gstack）、MCP（GitNexus）、项目工具（/db-ops）、Claude Code 原生能力，每个缺失时降级到什么。

## 设计原理

详见 `C:\Users\ZY\.claude\plans\effervescent-watching-spindle.md`（拆分设计 plan）。
