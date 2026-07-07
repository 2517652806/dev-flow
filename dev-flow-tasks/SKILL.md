---
name: dev-flow-tasks
description: "dev-flow 流水线 Phase 3：任务拆解。从 plan.md 派生有序、有依赖标记的任务列表（tasks.md）。这一阶段确定性派生，不调 superpowers。完成后提示用户下一步跑 /dev-flow-implement，不自动调下一阶段。Use when asked to '拆任务'、'/dev-flow-tasks'，或 plan.md 已通过闸门 ② 后做任务拆解。args = 可选的 <NNN>。"
---

# dev-flow-tasks — Phase 3：任务拆解

借鉴 spec-kit 的 `/speckit.tasks`：从 plan.md 派生有序、有依赖标记的任务列表。

**本 skill 独立运行——会话边界即闸门。完成后不会自动调下一阶段。**

## 何时启动

- plan.md 已通过用户确认（闸门 ②）
- 用户准备好开始拆分任务
- `/dev-flow-tasks [NNN]`

## Step 0 — 启动时必做

1. **解析 args**：有 `<NNN>` → 用；无 → 读 CURRENT；都没 → 报错
2. **校验前置产物**：
   - `.claude/specs/<NNN>/plan.md` 必须存在 → 否则提示先跑 `/dev-flow-plan`
   - `.claude/specs/<NNN>/.state/gate-2-approved` 必须存在 → 否则提示 "plan.md 未通过 gate-2，请先确认 plan"
3. **加载共享资源**：
   - 任务模板：`.claude/skills/dev-flow/templates/tasks.md`

## 工作步骤

1. **读 plan.md**
2. **按下列规则拆分任务**：
   - 每个新增 / 修改文件 → 至少 1 个 task
   - 每个 API endpoint → 1 个 task（含单元测试）
   - 每个数据库变更 → 1 个 task（含迁移脚本 + 验证查询）
   - 前端每个新页面 / 组件 → 1 个 task
   - 集成测试 → 单独 1 个 task
   - 文档 / CHANGELOG 更新 → 单独 1 个 task
3. **标依赖**：每个 task 标出 `blockedBy: [task-N]`
4. **标可并行**：互相独立的 task 标 `parallel: true`
5. **每个 task 写明**：
   - 编号（T001、T002…）
   - 标题
   - 描述（要改什么、放在哪）
   - 验证方式（什么命令 / 什么测试能证明它 done）
   - 依赖（blockedBy）
   - 并行标记
6. **写 tasks.md**：用 `templates/tasks.md` 的格式
7. **同步到项目可用的 todo 工具**（**tasks.md 是权威产物**，todo 工具只是会话内进度可见性）：
   - Claude Code 若提供 `TaskCreate` / `TaskUpdate`（单条 metadata + 状态）→ 用它，把 task 编号写进 metadata
   - 若只提供 `TodoWrite`（全量覆盖）→ 用它，每次状态变更 re-emit 整张表
   - 都没有 → 跳过；纯靠 tasks.md 跟踪
   - **不要假定特定工具存在**——调用前先确认

## tasks.md 结构

每个 task 一个小节：

```markdown
### T001 — <标题>

**描述**：<要改什么、改哪些文件>
**验证**：<跑什么命令、看什么输出能证明 done>
**依赖**：无 / blockedBy T000
**可并行**：是 / 否
```

## 退出动作（无独立闸门）

Phase 3 是机械派生，不设独立闸门（无需 gate-3-approved 这种状态文件）。

如果在 Phase 3 发现 plan.md 有遗漏或矛盾（例如方案里漏了一个文件），**回退到 plan**：
- 暂停写 tasks
- 提示用户："plan.md 似乎漏了 X / 矛盾在 Y，建议重跑 `/dev-flow-plan` 修订"
- 不要自己加戏

成功完成后：

```
✅ dev-flow-tasks 完成
- 产物：.claude/specs/<NNN>/tasks.md
- 任务数：<count>（含 <P> 个可并行）
- 依赖图：<简化文字版>

下一步：跑 `/dev-flow-implement` 开始按 tasks 顺序执行
```

**不要**自动调用 `/dev-flow-implement`——会话边界即闸门。

## 退出条件

- tasks.md 写完（权威产物，必有）
- todo 工具同步（best-effort，按当前环境支持的工具）
- 没有循环依赖（task A 依赖 B、B 又依赖 A）
- 每个 task 都有可验证的 done 标准

## 禁忌

- ❌ 一个 task 跨多个无关文件（一个 task 该聚焦一件事）
- ❌ 验证标准写成"看起来 ok"（必须具体到命令 / 测试名）
- ❌ 隐藏依赖（task B 实际需要 A 的结构但没标 blockedBy）
- ❌ 完成后自动调下一 skill
