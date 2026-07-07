---
name: dev-flow-quick
description: "dev-flow 简化通道：跳过 spec/plan/tasks/verify 仪式，直接做小改动。仅当满足 5 个门禁条件（≤3 文件 / ≤30 行 / 无 DDL / 无新 API / 无跨端 / 不违反 🔒）时使用。仍然走 TDD + 全量测试 + 宪章 🔒 兜底。Use when asked to '小改动'、'/dev-flow-quick'、'修个 bug'、'快速改一下'，或显式说"不走完整流水线"。args = 一句话需求。"
---

# dev-flow-quick — 小 feature 简化通道

**这不是完整流水线**——它是 dev-flow 体系下的"小改动逃生通道"，省去 spec / plan / tasks / verify 四份文档。

**适用场景**（必须全部满足，5 个里有一个不行就改走 `/dev-flow-specify`）：

| 条件 | 判断方式 |
|---|---|
| 改动 ≤ 3 个文件 | 用户预估 + 嗅探一下影响面 |
| 改动 ≤ 30 行有效代码 | 用户预估 |
| 无 DDL / DML 修改 | 不涉及加表 / 改列 / 改索引 / 数据迁移 |
| 无新 API endpoint | 不加新路由；改已有路由内部逻辑可以 |
| 无跨端契约变更 | 不改 API 请求 / 响应字段 |
| 不违反宪章 🔒 条款 | 读宪章自检 |

**典型场景**：bug fix 5 行 / 改个常量 / 调整日志 / 重命名变量 / 加 @Slf4j / 改 dependency 版本。

**不适用场景**：新功能 / 改业务逻辑 / 涉及多模块 / brownfield TDD（改造已有方法的核心）。

## 何时启动

- 用户说"小改一下"、"修个 bug"、"调整 X"、"快速做完"
- `/dev-flow-quick <一句话>`

## Step 0 — 预检（5 条门禁）

**用 AskUserQuestion 让用户自检**，命中任一"否"就停下来：

```python
AskUserQuestion(questions=[{
  "question": "本次改动满足以下全部条件吗？\n1. 改动 ≤ 3 个文件\n2. ≤ 30 行有效代码\n3. 无 DDL / 数据迁移\n4. 无新 API endpoint\n5. 无跨端契约变更",
  "header": "quick 模式门禁",
  "multiSelect": False,
  "options": [
    {"label": "全部满足，继续", "description": "进入 quick 流程"},
    {"label": "有不满足", "description": "改走 /dev-flow-specify 完整流程"},
    {"label": "不确定", "description": "我帮你估一下影响面"}
  ]
}])
```

"不确定" → 跑一次轻量影响嗅探（grep + 项目代码图谱 if available），然后再问一次。

**"有不满足" → 立即退出**，提示：
```
本改动不适合 quick 模式（[列出不满足的条件]）。
请改用 /dev-flow-specify <需求> 走完整流水线。
```

## Step 1 — 启动（如果通过门禁）

1. **解析 args**：args 必须有一句话需求
2. **嗅探 mode**：cwd 判断 backend / frontend / fullstack
3. **校验宪章存在**：
   - 对应 mode 的 `constitution-<mode>.md` 必须存在
   - 不存在 → 停止，提示先跑 `/dev-flow-constitution`（quick 仍受宪章约束）
4. **分配编号 + 创建目录**：
   ```bash
   # 用 state.sh 拿下一个 NNN
   NEXT_NNN=$(ls .claude/specs/ | grep -E '^[0-9]+' | awk -F- '{print $1}' | sort -n | tail -1 | awk '{printf "%03d", $1+1}')
   [ -z "$NEXT_NNN" ] && NEXT_NNN="001"
   SLUG=<从需求抽 kebab-case 关键词>
   DIR=".claude/specs/${NEXT_NNN}-q-${SLUG}"
   mkdir -p "$DIR/.state"
   echo "${NEXT_NNN}-q-${SLUG}" > .claude/specs/CURRENT
   touch "$DIR/.state/quick.flag"   # 标识 quick feature
   ```
   命名约定：**`<NNN>-q-<slug>`**，`-q-` 段让 status 列模式能识别 quick

## Step 2 — 写 intent.md（**唯一文档**，2 分钟）

intent.md 取代 spec + plan + tasks 三份文档。结构极简：

```markdown
# Quick Change <NNN>: <一句话需求>

**日期**：<YYYY-MM-DD HH:MM>
**Mode**：<backend / frontend / fullstack>

## 改动意图
<2-3 行说清为什么改 + 改成什么样>

## 预计涉及文件
- <file1>
- <file2>
- ...

## 宪章自检
- [ ] 不违反 🔒 第 N 章 ... （列对应 mode 宪章里所有 🔒 条款，逐一打勾）

## TDD 决策
- TDD-required / TDD-exempt（哪种？理由？）

## 完成情况（implement 后填）
- 测试结果：<mvn test PASS / FAIL>
- 实际改动文件：<git diff --name-only 结果>
- 实际改动行数：<git diff --shortstat 结果>
- commit hashes：<test / feat / refactor commits>
```

不写用户故事、不写验收标准、不画影响面 4 层表——quick 模式下这些都是 over-engineering。

**写完 intent.md → 暂停问用户**："这个改法对吗？"用户确认后才动代码。

## Step 3 — TDD 实现（复用 commit.sh）

跟完整流程的 TDD 节奏一样，**但只有一个隐式 task T001**：

### TDD-required（默认）

1. **🔴 红**：写测试 → 跑 → FAIL
   ```bash
   bash .claude/skills/dev-flow/scripts/commit.sh test <NNN> 001 "<intent 一句话>"
   ```
2. **🟢 绿**：写最小实现 → 跑 → PASS
   ```bash
   bash .claude/skills/dev-flow/scripts/commit.sh feat <NNN> 001 "<intent 一句话>"
   ```
3. **🔵 重构**（可选）

### TDD-exempt（如 dependency 升级 / 改常量 / 改注释）

直接改 + 跑测试 + commit：
```bash
bash .claude/skills/dev-flow/scripts/commit.sh chore <NNN> 001 "<intent 一句话>"
# 或 docs / refactor / build 视情况
```

**注**：commit.sh 仍会校验 TDD 顺序（feat/fix 需要前置 test commit），exempt 类用 chore/refactor/docs 绕开。

## Step 4 — 跑全量测试 + diff 审查

1. **全量测试必跑**（不允许像完整流程那样跑智能子集，因为 quick 没做影响面分析）：
   ```bash
   <按 mode 跑全量>   # mvn test / npm test / pytest / go test ./...
   ```

2. **失败** → 进入 systematic-debugging 循环（最多 3 次，跟完整流程一致）

3. **PASS** → 把 `git diff --stat`（或 `git diff main..HEAD`）给用户看：
   ```
   📋 quick 改动 diff：

   src/service/X.java | +5 -2
   src/test/XTest.java | +12 -0

   总：+17 -2，2 个文件

   ⚠️ 注意：本改动超出 quick 门禁（30 行 / 3 文件）？请确认。
   ```
   如果**实际改动**超出门禁 → 警告用户，可能事先估错了，建议补 spec.md 转完整流程（**不强制回退**，因为代码已经写完）。

## Step 5 — 完成 + 填 intent.md 末尾

在 intent.md 末尾"完成情况"段填：
- 测试结果
- 实际改动文件 / 行数
- commit hashes

**不写 gate-3-approved 状态文件**——quick 没有 verify 阶段。但写一个 `.state/quick-completed`，让 `dev-flow-status` 能识别已完成。

## Step 6 — 不归档（默认）

quick feature **默认不归档**：
- 不进 `.archive/`
- 不写 INDEX.md
- 不反哺宪章 evidence

理由：quick 改动通常无长期参考价值（bug fix / 小调整），git 历史能查到就够了。如果用户**明确说"这个 quick 也归档"** → 走 `bash .claude/skills/dev-flow/scripts/state.sh archive <NNN>`（state.sh archive 不区分 quick / full，照常处理）。

## 退出动作

```
✅ dev-flow-quick 完成
- intent.md：.claude/specs/<NNN>-q-<slug>/intent.md
- 改动：<N> 个文件 / +<X> -<Y> 行
- commits：<count> 个
- 测试：PASS

下一步：
- 创建 PR → /ship
- 不归档（quick 默认）
- 想归档 → bash .claude/skills/dev-flow/scripts/state.sh archive <NNN>
- 想清掉 quick 目录（PR 合并后） → rm -rf .claude/specs/<NNN>-q-<slug>
```

## 与完整流程的关系

| 维度 | `/dev-flow-specify` 全链 | `/dev-flow-quick` |
|---|---|---|
| 产物文档数 | 4-5（spec + plan + tasks + verify ± constitution）| 1（intent.md） |
| 闸门数 | 4（gate-0/1/2/3）| 1（Step 0 门禁 + Step 2 用户确认） |
| 强制人审触发器 | Phase 2 + Phase 7 | Step 0 + Step 4 实际超出门禁时 |
| TDD 强制 | ✅ | ✅（同一份 commit.sh） |
| 宪章 🔒 兜底 | ✅ | ✅ |
| 影响面 4 层 | ✅（plan.md 强制 ） | ❌（quick 不分析） |
| 测试归档 | ✅ test-reports/ 完整 | ❌（只 commit + 跑全量） |
| 自动归档反哺 | ✅（L1/L2/L3） | ❌（默认不归档） |
| smart resume | ✅ | ❌（一次性，无 resume 概念） |
| 总成本 | 1-3 小时仪式 | 5-10 分钟仪式 |

**核心权衡**：quick 牺牲"影响面分析 + 长期可追溯"换"50 分钟成本变 5 分钟"。**只在你确信改动真的小**时用。

## 边界与禁忌

- ❌ 改造现有方法的核心逻辑（brownfield TDD，必须走完整 specify）
- ❌ 新功能（不论多小，先 specify）
- ❌ 涉及 schema / API / 跨端契约（不论多小，必须留 plan 痕迹）
- ❌ HIGH/CRITICAL 风险 symbol（grep caller 数量 > 5 就别 quick）
- ❌ 跳过 TDD 顺序（commit.sh 仍然拦）
- ❌ 跳过宪章 🔒 自检（intent.md 自检表不能空着）
- ❌ 跳过全量测试（智能跑测试是 implement 的特权，quick 必须全量）
- ❌ 完成后自动调下一 skill（同分段模式原则）

## 何时该升级到完整流程

quick 跑到一半发现：
- 实际影响 > 估计（如 grep 一下发现要改 8 个文件）
- 触碰到 🔒 条款的边界（自检发现可能违反）
- 用户中途想加功能

→ **暂停**，把 intent.md 改成 `.archive/aborted/` 或直接删，提示用户跑 `/dev-flow-specify` 重新走完整流程。已经做的代码改动**保留**（git 不丢），重新走 specify 时把代码当作"已有起点"。
