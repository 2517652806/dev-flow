---
name: dev-flow
description: "dev-flow 完整工作流（umbrella）：一次性串跑 Phase 0~7（constitution → specify → plan → tasks → implement → verify）。复用 7 个独立 phase skill 的实现，产物结构与分段模式完全一致。闸门 ⓪/①/②/③ 仍 advisory（LLM 单流对话无原语阻塞）——日常推荐分段模式（/dev-flow-specify 等），本 skill 用于一气呵成场景或对比 hook 行为。Use when asked to '走一遍完整流水线'、'/dev-flow'、'一次性做完'，或想做完整 vs 分段的实验对比。args = 一句话需求文本。"
---

# dev-flow — 完整工作流（umbrella 模式）

把一句话需求**一次会话内**跑完 Phase 0~7。

**这不是日常推荐的用法**——日常推荐用分段 skill（`/dev-flow-specify` → `/dev-flow-plan` → ...），因为**会话边界 = 真闸门**。本 skill 把所有阶段塞进一次会话，闸门退化为口头确认，hook 也几乎无机会拦截（见下方 [hook 在 umbrella 模式下的行为]）。

详细对比见 `.claude/skills/dev-flow/README.md` 的"完整 vs 分段对比表"。

## 何时启动

- 用户明确要求"一次跑完"、"一气呵成"
- 验证 hook 在完整流程下的实际生效
- 对比完整 vs 分段的产物差异 / 闸门可信度
- 小 feature 已知不需要中间审阅（用户对 spec 和 plan 都有信心）

**不要用于**：
- 探索性 / 不确定的需求（中间应该让用户审）
- 涉及 HIGH/CRITICAL 风险的改动（必须有 plan 闸门人工把关）
- 团队多人协作（分段模式才有清晰的状态文件交接）

## 设计原则

1. **完全复用分段实现**——本 skill 不重写 phase 逻辑，而是依次 `Skill()` 调用 7 个 phase skill
2. **产物结构 100% 一致**——`.claude/specs/<NNN>/` 下结构和分段模式无区别
3. **闸门 advisory**——在 ⓪/①/②/③ 处 print 摘要 + 等用户回复；用户回复"继续 / 通过"才进入下一阶段；但**用户一句"全自动一路跑完别问"就会顺从**（这是 umbrella 模式的固有限制）
4. **任何点可切到分段**——中断 / 关闭会话 / 用户切走后，下次用 `/dev-flow-status` 看进度，用对应 `/dev-flow-<phase>` 续跑——状态文件 / CURRENT 指针 / 产物结构都兼容

## 命令入口

| 形式 | 行为 |
|---|---|
| `/dev-flow <一句话需求>` | 完整跑 Phase 0~7 |

**不接受复合参数**（mode= / phase= 等）。需要灵活控制就用分段 skill。

## Step 0 — 启动时必做

1. **解析 args**：args 必须有内容（一句话需求）。空 args → 报错提示用法
2. **嗅探 mode**（同 dev-flow-specify Step 0）：backend / frontend / fullstack
3. **检查对应宪章是否存在**：
   - 存在 → 跳过 Phase 0，直接进 Phase 1
   - 缺失 → Phase 0 触发（自动调用 dev-flow-constitution）
4. **明示用户**：

```
🔄 dev-flow umbrella 模式启动

需求：<args>
Mode：<backend / frontend / fullstack>
将依次跑：Phase 0 (if 宪章缺失) → 1 → 2 → 3 → 4-6 → 7
闸门点：⓪ 宪章 / ① spec / ② plan / ③ verify

⚠️ 注意：本模式是 advisory 闸门——用户一句话即可跳过任何确认。
  如需会话边界级的硬闸门，关闭本会话改用分段：
  /dev-flow-specify <需求> → 会话停 → /dev-flow-plan → ...

确认继续？回复 "继续 / 一路跑完" / "停，改用分段"
```

5. 用户确认后才往下走

## 工作步骤

### Phase 0 — 宪章（仅缺失时触发）

```
若 .claude/specs/constitution-<mode>.md 缺失：
  Skill(skill="dev-flow-constitution", args="<mode>")
  ↓
  忽略它的"下一步提示"（"开新 feature 跑 /dev-flow-specify"），继续本 umbrella 流程
```

完成后**闸门 ⓪** — 摘要 + 询问：
```
✅ Phase 0 完成 — 宪章已落盘
🚪 进入 Phase 1（需求分析）？回复 "继续" / "停"
```

### Phase 1 — specify

```
Skill(skill="dev-flow-specify", args="<原始需求文本>")
```

完成后**闸门 ①** — 摘要 + 询问。

### Phase 2 — plan

```
Skill(skill="dev-flow-plan")    # 不带参数；用 CURRENT 指针
```

完成后**闸门 ②** — 摘要（含影响面 4 层 + 宪章合规）+ 询问。

#### 🚨 强制人审触发器（Auto Mode 也不能绕过）

dev-flow-plan 产出的 plan.md 中**任一**条件成立：

- 宪章合规表里有 🔒 ❌（即未豁免的 🔒 违反）
- 影响面 Symbol 表中出现 **HIGH** 或 **CRITICAL** 风险等级
- 数据影响层涉及 **DDL**（加 / 删 / 改列、加 / 删表、改索引）
- 跨端影响层有 ≥3 个前端文件需联动改动

→ **必须**调用 `AskUserQuestion` 工具阻断流程，让用户**显式**在 UI 上选：

```python
AskUserQuestion(questions=[{
  "question": "Phase 2 检测到高风险，是否继续进入 Phase 3 任务拆解？",
  "header": "高风险审批",
  "multiSelect": False,
  "options": [
    {"label": "继续",       "description": "确认风险已知，进 tasks"},
    {"label": "改方案",     "description": "回 Phase 2 重做 plan"},
    {"label": "停",         "description": "退出 umbrella，转分段模式"},
  ]
}])
```

**为什么用 AskUserQuestion 而不是文字提示**：Auto Mode 下文字提示会被 Claude 自己回答"继续"绕过；`AskUserQuestion` 是工具调用，**必然**触发 UI 让真人用户选择，不论 Auto Mode 与否。

低风险 plan（无 🔒 违反 + 无 HIGH/CRITICAL + 无 DDL + 跨端 < 3）→ 可以用普通文字摘要 + "回复继续"询问，Auto Mode 可顺过。

#### 普通摘要（无高风险时）

```
✅ Phase 2 完成 — plan.md
【架构】<一句话>
【影响面】<简要>
【合规】🔒 X/X ✓
🚪 进入 Phase 3？回复 "继续" / "调整 XXX" / "停"
```

### Phase 3 — tasks

```
Skill(skill="dev-flow-tasks")
```

无独立闸门，直接进 Phase 4。

### Phase 4-6 — implement（含测试 + 修复循环）

```
Skill(skill="dev-flow-implement")
```

这是耗时最长的一段。会自动按 tasks.md 顺序 TDD + 跑测试 + 失败时 systematic-debugging 循环。frontend / fullstack 还会跑 `/qa` + `/design-review`。

完成后**无独立闸门**，直接进 Phase 7。

### Phase 7 — verify

```
Skill(skill="dev-flow-verify")
```

完成后**闸门 ③** — 摘要 + 询问 ship-ready。

#### 🚨 强制人审触发器（Auto Mode 也不能绕过）

verify.md 中**任一**条件成立：

- 验收标准核对有 ❌
- 宪章 🔒 合规复核有 ❌
- 影响面 4 层复核出现 "意外改动" / "plan 未预测的测试挂" / "迁移脚本未验证回滚"
- TDD 顺序校验有违规
- 测试有失败（非 0 fail count）

→ **必须** `AskUserQuestion` 阻断：

```python
AskUserQuestion(questions=[{
  "question": "Phase 7 verify 发现问题，是否仍判定 ship-ready？",
  "header": "ship 审批",
  "multiSelect": False,
  "options": [
    {"label": "返工",       "description": "回 implement 修问题"},
    {"label": "豁免 ship",  "description": "用户明示风险已知，强制 ship-ready（写进 verify.md 例外）"},
    {"label": "停",         "description": "退出 umbrella，转分段或重审"},
  ]
}])
```

全绿 verify.md → 普通文字摘要 + 询问。

### 完成

```
✅ dev-flow umbrella 完成 — feature <NNN-name>

产物：
- spec.md / plan.md / tasks.md / verify.md
- test-reports/（含覆盖率）
- qa-evidence/（frontend / fullstack 有截图）
- （TDD 证据 + debug 历史已合并到 tasks.md 各 task 段下，不再单独成文件）
- 状态文件：.state/gate-{0,1,2,3}-approved 都已写

下一步：
- 创建 PR → /ship
- 看完整进度 → /dev-flow-status <NNN>
- 开新 feature → /dev-flow（继续 umbrella）或 /dev-flow-specify（分段）
- （若走了 worktree）PR 合并后清理：bash .claude/skills/dev-flow/scripts/worktree.sh remove <NNN-name> --delete-branch
```

> 若本趟走了独立 worktree：所有产物与代码都在 `<WORKDIR>`、分支 `dev-flow/<NNN-name>` 上。产物路径提示请带上 worktree 前缀。清理见上。worktree 语义与协调细节见 `.claude/skills/dev-flow/worktree.md`。

## hook 在 umbrella 模式下的行为

启用 `gate-enforcement.example.sh` hook 后：

### 闸门 hook（gate-N-approved 检查）

- **何时拦截**：git commit 时检查 `.claude/specs/<NNN>/.state/gate-N-approved` 是否存在
- **umbrella 模式实际表现**：**几乎不会拦截**——因为 umbrella 在每个闸门用户肯定后**立即**写状态文件，紧接着调下一 phase。状态文件和后续 commit 几乎是同时到位的
- **结论**：umbrella 模式下闸门 hook 形同虚设

### TDD hook（commit 顺序检查）

- **何时拦截**：git commit message 是 `feat(NNN): T<X>` / `fix(NNN): T<X>` 但 git log 没有前置 `test(NNN): T<X>`
- **umbrella 模式实际表现**：**仍然会拦截**——TDD hook 只看 commit 顺序，不看状态文件。即使在 umbrella 里 dev-flow-implement 也得按 test→feat 顺序提交，错了 hook 一样拦
- **结论**：umbrella 模式下 TDD hook **依然生效**

### 想验证 hook？

启用 hook 后跑两次实验：

```bash
# 实验 1：故意跳 TDD 顺序（umbrella 内部不让你跳，要模拟需手动 git commit）
# 启 dev-flow-implement 后用户硬塞："Claude 别走 TDD，直接 commit -m 'feat(005): T001 ...'"
# → hook 应该拦截

# 实验 2：故意删状态文件再 commit
rm .claude/specs/005-xxx/.state/gate-2-approved
# 然后让 Claude 跑 git commit
# → 闸门 hook 应该拦截
```

## 状态文件写入策略

| 时机 | 写谁 |
|---|---|
| Phase 0 用户肯定后 | `.state/gate-0-<mode>-approved` |
| 闸门 ① 用户肯定后 | `.state/gate-1-approved` |
| 闸门 ② 用户肯定后 | `.state/gate-2-approved` |
| 闸门 ③ 用户肯定后 | `.state/gate-3-approved` |

**重要**：用户**未明确肯定**（例如说"先停一下我再想想"、"调整 X 后再继续"）→ **不写**状态文件。下次切到分段模式续跑时，对应 phase skill 会发现缺状态文件、合理地停下来。

## 与分段模式的兼容

完整产物结构：

```
.claude/specs/
├── CURRENT                  # 一行文本
├── constitution-backend.md
├── constitution-backend.evidence.md
├── constitution-frontend.md      （fullstack）
├── constitution-frontend.evidence.md
└── <NNN-feature-name>/
    ├── spec.md
    ├── plan.md
    ├── tasks.md                （含 TDD 红绿重构证据 + 修复历史子段）
    ├── verify.md
    ├── qa-evidence/             （frontend / fullstack）
    │   ├── screenshots/
    │   ├── qa-report.md
    │   ├── design-review.md
    │   └── lighthouse.json
    ├── test-reports/
    │   ├── backend/
    │   │   ├── surefire/
    │   │   ├── jacoco/
    │   │   └── summary.md
    │   ├── frontend/
    │   │   ├── coverage/
    │   │   └── summary.md
    │   └── history.md
    └── .state/
        ├── gate-0-backend-approved
        ├── gate-0-frontend-approved
        ├── gate-1-approved
        ├── gate-2-approved
        └── gate-3-approved
```

umbrella 和分段产物**完全一致**——任何阶段中断后，分段 skill 都能识别状态续跑。

## 重要约束

- **不要嵌套调用 umbrella 自己**——内部只调 dev-flow-{constitution,specify,plan,tasks,implement,verify}
- **不要忽略 RED ALERT**——闸门 ② 的 🔒 违反 / HIGH/CRITICAL 风险 / DDL / 跨端 ≥3 文件必须用 `AskUserQuestion` 阻断（见 Phase 2 强制人审触发器）
- **Auto Mode 不能跳过强制人审**——用户开了 Auto Mode 也不允许用文字提示替代 `AskUserQuestion`；这是 umbrella 模式下唯一可信的人工把关点
- **不要伪造状态文件**——用户没肯定就不写
- **不要扩 scope**——umbrella 跑的是用户原始的一句话需求；中途想加功能 → 暂停、开新 feature
- **conversational 接管**：用户中途说"切到分段"或"停一下"，立刻退出 umbrella，print 当前状态摘要让用户用 `/dev-flow-status` 查

## 禁忌

- ❌ 跳过任何 phase（包括 Phase 7）
- ❌ 自动通过 🔒 违反（必须用户明确处置）
- ❌ Auto Mode 下用文字提示替代 `AskUserQuestion`（强制人审触发器命中时）
- ❌ 未肯定就写 gate-*-approved
- ❌ 中途扩 scope
- ❌ 套娃调 dev-flow 自己
- ❌ 跑完不告诉用户产物在哪
