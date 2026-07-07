---
name: dev-flow-implement
description: "dev-flow 流水线 Phase 4+5+6 合并：按 tasks.md 顺序实现代码（每任务 TDD）+ 跑测试 + 失败时 systematic-debugging 循环。所有任务通过且测试 PASS 后停。完成后提示用户下一步跑 /dev-flow-verify，不自动调下一阶段。Use when asked to '开始实现'、'/dev-flow-implement'，或 tasks.md 就绪。args = 可选的 <NNN>。"
---

# dev-flow-implement — Phase 4+5+6：实现 + 测试 + 修复

借鉴 spec-kit 的 `/speckit.implement`：按 tasks.md 顺序执行，每任务内部走 TDD；测试失败立即进入 systematic-debugging 循环。

**测试和修复不拆成独立 skill**——它们与实现是同一个心理任务"把代码做对"。强行拆开会需要在 skill 间传递失败状态，复杂度爆炸。

**本 skill 独立运行——会话边界即闸门。完成后不会自动调下一阶段。**

## 何时启动

- tasks.md 已就绪
- 用户准备好动手写代码
- `/dev-flow-implement [NNN]`

## Step 0 — 启动时必做

1. **解析 NNN（必用 state.sh，不要直接读 CURRENT）**：
   ```bash
   NNN=$(bash .claude/skills/dev-flow/scripts/state.sh resolve-nnn "<arg or empty>")
   ```
   解析失败（没 arg 也没 CURRENT）→ 报错让用户给参数
2. **Smart resume 检测**（避免漫长 implement 跑错 feature）：
   ```bash
   bash .claude/skills/dev-flow/scripts/state.sh detect-ambiguous-resume "$NNN"
   ```
   stdout 是 `ambiguous` 时**必须暂停**，把 stderr 的提示给用户看，问"继续 $NNN 还是切到 X / Y？"——用户明示后再往下走
3. **校验前置产物**：
   - `.claude/specs/$NNN/tasks.md` 必须存在 → 否则提示先跑 `/dev-flow-tasks`
   - `bash .claude/skills/dev-flow/scripts/state.sh gate-check $NNN 2 plan.md` 必须返回 0
   - 注：tasks 不设独立闸门，所以不检 gate-3
4. **嗅探 mode**：从 spec.md / plan.md 读固化的 mode
5. **加载共享资源**：
   - mode 速查：`.claude/skills/dev-flow/modes/<mode>.md`
   - 宪章 rules：用于 TDD 写测试时参照（例如"写操作必须有单测"）
6. **检查 CLAUDE.md 中的强制工具**：
   - 有 GitNexus → 每次 commit 前必跑 `gitnexus_detect_changes()`
7. **检查是否已 in-progress**：读 tasks.md 看是否有任务标记为 in_progress；若有，问用户"上次中断在 T<N>，从哪继续？"
8. **跨 feature 冲突检查**：扫 `.claude/specs/` 找所有 in-progress feature（有 spec.md 但无 verify.md），列出来给用户：
   ```
   ⚠️ 检测到其他 in-progress feature：
     - 003-fix-rebate-calc    (plan 阶段)
     - 004-add-billboard      (implement 进行中)
   
   本 feature (005) 影响面：
     - 文件：<受影响 controller / service 路径>, ...
     - 数据表：consume_table（加列）
   
   请确认：本 feature 的改动是否与上述 feature 有冲突？
     - 改同一文件 → git merge 时会冲突
     - 改同一数据表 → 迁移脚本可能互相覆盖
     - 改同一 API endpoint → 前端契约会矛盾
   
   回复 "继续 / 有冲突，先处理 <NNN>" 决定。
   ```
   用户确认无冲突或处理完再继续。

## 调用的 superpowers

```
# 编排层（按整个 tasks.md 调度）
Skill(skill="superpowers:subagent-driven-development")  # 当 tasks 中有 parallel:true 的独立任务
# 或
Skill(skill="superpowers:executing-plans")              # 当任务强耦合需要串行

# 每个 task 内部
Skill(skill="superpowers:test-driven-development")

# 测试失败时
Skill(skill="superpowers:systematic-debugging", args="<具体失败信息>")
```

## 选择编排器的规则

| 情况 | 用什么 |
|---|---|
| tasks.md 里有 ≥2 个 `parallel: true` 的任务 | `subagent-driven-development` 派发并行 subagent |
| tasks 全部串行、强依赖 | `executing-plans` 单线程跑 |
| 单任务 feature | 直接 TDD，不用编排器 |

## 工作步骤（每个 task）

> 以下步骤里的"更新 todo 状态"按 dev-flow-tasks step 7 选好的工具操作（TaskUpdate 或 TodoWrite re-emit）。若环境无 todo 工具，跳过 todo 步骤。**tasks.md 才是权威**——必须更新。

**完整 TDD 节奏（红绿重构 / Commit 工具 / exempt 流程）见**：`.claude/skills/dev-flow/playbooks/tdd-cycle.md`

下方仅保留主 skill 必须知道的判断要点（细节去 playbook 看）：

- **每个 task 开始时**：按豁免清单（见 playbook）判断 `tdd: required` / `tdd: exempt`，记到 tasks.md
- **TDD-required**：红 → 绿 → 重构 三步，每步用 `commit.sh` 提交，顺序违反由 commit.sh + hook 双重兜底
- **TDD-exempt**：跳红绿重构、直接改 + 跑测试 + 提交（type 用 chore / refactor / docs，不用 feat）；exempt 理由必须记到 tasks.md 对应 task 的 `**TDD**: exempt（理由）` 行
- **commit 必须走脚本**：`bash .claude/skills/dev-flow/scripts/commit.sh <type> <NNN> <X> "<title>"`

## 测试 + 修复循环（Phase 5+6 合并）

**完整内容（智能跑测试 / 全量跑测试 / 归档 / summary / history / 修复循环）见**：`.claude/skills/dev-flow/playbooks/test-and-fix.md`

主 skill 必须知道的：
- **智能跑测试**优先（plan.md 的"测试影响"表给的命令），每 ≥3 个 task 后跑一次全量做健康检查
- **测试报告必归档**到 `.claude/specs/<NNN>/test-reports/`；源路径在 `modes/<mode>.md` 定义
- **失败进 systematic-debugging 循环**：根因 → 修 → 重跑；同一失败 ≥ 3 次未修 → 停下来问用户

## 前端 / 全栈 UI 改动（frontend / fullstack mode 必跑）

完整自动化 QA 流程（前置准备 / 项目内置测试 / `/qa` / `/design-review` / `/benchmark` / 证据落地 / 失败处理 / skill 协作总表）见：`.claude/skills/dev-flow/playbooks/frontend-qa.md`

主 skill 必须知道的：
- frontend / fullstack 必跑；纯后端 feature 可跳过
- 鉴权页必须先 `Skill(skill="setup-browser-cookies")`，否则 `/qa` 卡登录页
- `/qa` 三档（Quick / Standard / Exhaustive）按 feature 重要程度选
- `/qa` 和 `/design-review` 都自带"改源码 → 重测 → 再修"循环，每个修复独立 commit
- 同一场景 ≥ 3 次循环仍失败 → 停下来问用户
- 证据落到 `.claude/specs/<NNN>/qa-evidence/`，verify.md 引用

## Phase 4 期间不打扰用户

implement 全过程**全自动连跑**，除非：
- 出现破坏性操作（删表、force push、删大量文件）
- 出现 HIGH/CRITICAL 风险且 plan 阶段没确认过
- 卡死（>3 次 systematic-debugging 仍未修复）

这三种情况立刻暂停问用户。

## 退出动作

成功完成（所有 task completed + 全量测试 PASS + 手工 QA PASS）后：

1. **记 last-active**（让后续 smart resume 检测能识别本次活动）：
   ```bash
   bash .claude/skills/dev-flow/scripts/state.sh record-active "$NNN" implement
   ```

2. **打印总结**：
   ```
   ✅ dev-flow-implement 完成
   - 任务：<N>/<N> completed
   - 测试：mvn test PASS / npm lint+build PASS / 手工 QA PASS
   - 修复循环：<count> 次（详见 tasks.md 各 task 的 🔧 修复 段，如有）
   - 提交：<count> 个 commit

   下一步：跑 `/dev-flow-verify` 做最终验收
   ```

**不要**自动调用 `/dev-flow-verify`——会话边界即闸门。

implement 阶段**没有 gate-X-approved 状态文件**（验收在 verify 阶段做）。

## 失败处理

- 测试失败 → systematic-debugging 循环（不要硬改）
- 找不到根因 → 退回 `/dev-flow-plan` 重新评估方案（spec/plan 可能漏了什么）
- 用户中途要改需求 → 暂停 implement，提示用户跑 `/dev-flow-specify` 修需求，已完成的 task commit 保留

## 禁忌

- ❌ 跳过测试直接写实现（除非 task 已被 Step 0 标 `tdd: exempt`）
- ❌ TDD task 第一版测试直接通过（说明没测到改造点）
- ❌ 把测试和实现塞到一个 commit（违反 TDD 顺序校验）
- ❌ 测试失败就改测试让它过（必须改实现或承认方案错）
- ❌ 一个 commit 跨多个 task
- ❌ 把 task 改类型（exempt → required 或反之）来逃 TDD
- ❌ Phase 4 期间临时扩大 scope（"顺便重构一下 X"）——违反第零章 YAGNI
- ❌ 完成后自动调下一 skill
