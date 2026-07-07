# Tasks — <NNN-feature-name>

> Phase 3 产物。基于 plan.md 派生。**本文件是权威**——可选同步到 todo 工具（TaskCreate / TodoWrite，按环境支持）只为会话内进度可见。
>
> **本文件随 implement 累加 TDD 证据 + debug 历史**——不再单独维护 `tdd-log.md` / `debug-log.md`（旧版有这两个文件，从本版起合并进每个 task 段下）。

## 元信息

- **基于 Plan**：`.claude/specs/<NNN>/plan.md`
- **总任务数**：N
- **可并行任务数**：M

## 执行顺序图

```
T001 ─→ T002 ─→ T004 ─┐
                       ├─→ T006
T003 ────────────────→ T005 ─┘
```

> T001/T002/T004 一条链；T003/T005 一条链；最后汇合到 T006。
> T001 和 T003 可以**并行**起步。

## 任务清单

### T001 — <标题>

- **描述**：要改什么、改哪些文件
- **影响文件**：
  - `path/to/file1.java`
  - `path/to/file2.xml`
- **验证**：跑什么命令、看什么输出能证明 done
  - 例如 `mvn test -Dtest=XxxServiceImplTest`
- **依赖**：无
- **可并行**：是
- **预估**：S / M / L
- **TDD**：required / exempt（理由）
- **状态**：pending / in_progress / ✅ completed

<!-- implement 期由 dev-flow-implement 自动填的 TDD + debug 证据，写在 task 下面 -->
<!-- 完成前为空；完成后 dev-flow-verify 会读这块做合规复核 -->

#### 🔴 红阶段证据（TDD-required 才填）

- **命令**：`mvn test -Dtest=XxxServiceImplTest#methodA`
- **失败片段**：

  ```
  <stack trace / assertion 关键行>
  ```
- **commit**：`test(NNN): T001 ...` → `<hash>`

#### 🟢 绿阶段

- **commit**：`feat(NNN): T001 ...` → `<hash>`

#### 🔵 重构（可选）

- **commit**：`refactor(NNN): T001 ...` → `<hash>`

#### 🔧 修复（仅当跑测试失败进 systematic-debugging 时填）

- `<时间戳>` — `<错误简述>`
  - **根因**：...
  - **修复**：`fix(NNN): T001 ...` → `<hash>`
  - **预防**：是否需要新增测试 / 改 plan

### T002 — <标题>

- **描述**：...
- **影响文件**：...
- **验证**：...
- **依赖**：blockedBy T001
- **可并行**：否
- **预估**：M

### T003 — ...

...

### Tnnn — Final wiring / 手工 QA

- **描述**：路由注册、菜单接入、跑 lint + 构建 + 手工 QA
- **验证**：
  - `npm run lint` PASS
  - `npm run build:test` PASS
  - 手工 QA 全部场景过
- **依赖**：blockedBy 所有前面的 task
- **可并行**：否
- **预估**：S

## 完成判定

所有 task 在 tasks.md 标 completed（todo 工具状态可选，按环境而定）后才进入 Phase 5 test。
