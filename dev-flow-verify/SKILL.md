---
name: dev-flow-verify
description: "dev-flow 流水线 Phase 7：验收。对照 spec 验收标准 + 宪章合规复核（用实际代码验证），调 superpowers:verification-before-completion 做最终把关，产出 verify.md + ship-ready 判定。完成后提示用户跑 /ship 创建 PR，不自动调下一阶段。Use when asked to '做验收'、'/dev-flow-verify'，或 implement 完成后做最终检查。args = 可选的 <NNN>。"
---

# dev-flow-verify — Phase 7：最终验收

借鉴 spec-kit 没有的最后一道工序。**必跑，不可跳过**（advisory；hook 可强制）。

**本 skill 独立运行——会话边界即闸门。完成后不会自动调下一阶段。**

## 何时启动

- implement 阶段完成（所有 task 在 tasks.md 标 completed + 测试 PASS）
- 用户准备验收 + 创建 PR
- `/dev-flow-verify [NNN]`

## Step 0 — 启动时必做

1. **解析 NNN（用 state.sh）**：
   ```bash
   NNN=$(bash .claude/skills/dev-flow/scripts/state.sh resolve-nnn "<arg or empty>")
   ```
2. **Smart resume 检测**：
   ```bash
   bash .claude/skills/dev-flow/scripts/state.sh detect-ambiguous-resume "$NNN"
   ```
   stdout 是 `ambiguous` 时暂停问用户——verify 阶段读错 feature 比 implement 更危险（会写错 verify.md / gate-3-approved）
3. **校验前置产物**：
   - `bash .claude/skills/dev-flow/scripts/state.sh gate-check $NNN 1 spec.md` 必须返回 0
   - `bash .claude/skills/dev-flow/scripts/state.sh gate-check $NNN 2 plan.md` 必须返回 0
   - `.claude/specs/$NNN/tasks.md` 必须存在
   - tasks.md 中所有 task 必须标为 completed → 否则提示"还有 N 个任务未完成，请先跑 `/dev-flow-implement` 完成"
3. **嗅探 mode**：从 spec.md / plan.md 读固化的 mode
4. **加载共享资源**：
   - 宪章 rules（按 mode）：`.claude/specs/constitution-<mode>.md`（fullstack 两份都读）
   - 宪章 evidence（可选，做漂移检测时用）

## 调用的 superpowers

```
Skill(skill="superpowers:verification-before-completion")
```

口号：**evidence before assertions always**。

## 工作步骤

1. **核对 spec.md 的验收标准**：逐条勾，每条贴证据（测试名 / 手工 QA 截图 / 日志片段）

2. **跑全量测试 + 归档报告**（必须，覆盖 implement 期可能只跑智能子集的盲点）：
   - 按 mode 跑完整测试套件
   - 测试报告归档到 `.claude/specs/<NNN>/test-reports/`（见 implement skill 的归档命令）
   - 读 surefire / jacoco / coverage 数据，把覆盖率数字记下来用于 verify.md

3. **核对 plan.md 的影响面（4 层全跑）**：

   | 层 | 核对方式 | 何时算通过 |
   |---|---|---|
   | Symbol 影响 | backend：`gitnexus_detect_changes({scope: "all"})` | 实际改动 ≈ plan 预期 |
   | 测试影响 | 实际跑挂的测试 ⊆ plan 列的测试影响表 | 没有 plan 没预测到的测试挂 |
   | 数据影响 | DDL 已走 `db-ops`；mapper XML 引用方都已同步更新 | 数据迁移脚本可成功执行 + 回滚 |
   | 跨端影响 | 前端引用方（plan 列的）都已联动改完 | 前端 build + qa 通过 |

   如有意外改动 → 解释或回滚

4. **宪章合规复核**：
   - 对照 plan.md 的"宪章合规"表
   - 逐条**用实际代码验证**（不只是文档承诺）。例如：
     - 后端宪章 第二章"API 用统一包装类返回" → grep 实际 controller 返回类型
     - 后端宪章 第四章"写操作必须单测" → 看 commit 是否含对应测试文件
     - 后端宪章 第四章 🔒 TDD 流程 → `git log` 验证 `test(NNN): T<X>` 早于 `feat(NNN): T<X>`
     - 前端宪章 第二章"API 调用必须经统一实例" → grep 看是否有裸 axios/fetch
     - 第七章 "提交前跑变更检测" → 验证最后一次输出
   - 🔒 条款 100% 必须 ✅；任何 ❌ 都阻塞 ship-ready

5. **跑 verification-before-completion**：让它做最终把关

6. **写 verify.md**（按下方格式）

7. **闸门 ③（advisory）**：摘要给用户

8. **用户明确肯定后**：写状态文件 + 提示下一步

## verify.md 格式

```markdown
# Verify — <NNN-feature-name>
日期：<YYYY-MM-DD>

## 验收标准核对
| # | 标准 | 状态 | 证据 |
|---|---|---|---|
| 1 | spec.md AC#1 原文 | ✅ | 测试名 / QA步骤 |
| 2 | ... | ✅ | ... |

## 宪章合规复核（backend）  <!-- fullstack 需要 backend + frontend 两份 -->
| 宪章条款 | 验证方式 | 状态 |
|---|---|---|
| 第一章 分层 🔒 | 看 controller 是否只调 service | ✅ |
| 第二章 响应规范 🔒 | grep 实际响应包装类 | ✅ |
| 第四章 测试 🔒 | 看本 PR 是否含对应测试文件 | ✅ |
| 第七章 工具强制 🔒 | 最后变更检测的输出 | ✅ |

## 测试报告（最后一次全量跑）

- **命令**：`mvn test` / `npm test` / ...
- **总数**：<N>
- **通过**：<N>
- **失败**：<N>（如有，附测试名 + 链接）
- **跳过**：<N>
- **行覆盖率**：<X%>（来自 jacoco / istanbul，如启用）
- **分支覆盖率**：<X%>
- **报告位置**：
  - Backend surefire：[test-reports/backend/surefire/](test-reports/backend/surefire/)
  - Backend jacoco：[test-reports/backend/jacoco/index.html](test-reports/backend/jacoco/index.html)
  - Frontend coverage：[test-reports/frontend/coverage/lcov-report/index.html](test-reports/frontend/coverage/lcov-report/index.html)
  - 历史趋势：[test-reports/history.md](test-reports/history.md)

## TDD 合规复核

- **TDD-required tasks**：<count>
- **TDD-exempt tasks**：<count>
- **git log 顺序校验**：✅ 所有 feat/fix(NNN): T<X> 都有前置 test commit / ❌ 违规清单

## 影响面 4 层复核

### Symbol 影响
- 预期改动：<plan 里列的文件数 / Symbol 数>
- 实际改动（`git diff --stat`）：<N>
- `gitnexus_detect_changes()` 结果：✅ expected / ⚠️ unexpected: <列出>

### 测试影响
- plan 预测受影响：<count> 个测试
- 实际跑挂的：<count> 个
- 落差分析：✅ 子集关系 / ⚠️ 有 plan 未预测到的 <列出>

### 数据影响（如适用）
- DDL 已执行：✅ 测试库 / ⚠️ 生产库待执行
- mapper XML 引用方都已同步：✅ / ❌ 还有 <count> 处
- 迁移脚本可回滚：✅ 已验证 / ❌ 未验证

### 跨端影响（fullstack 适用）
- plan 列的前端引用方都已联动改完：✅ / ❌ 遗漏 <列出>
- 前端 build + qa 通过：✅ / ❌

## 跨 feature 检查（如有并行 feature）

- 其他 in-progress feature：<列出>
- 与本 feature 的冲突点：<无 / 列出>

## 遗留 TODO
- [ ] ...（如有）

## 结论
✅ ship-ready / ❌ 需返工（原因：...）
```

## 退出动作

1. **闸门 ③（advisory）**：

```
✅ Phase 7 完成 — `.claude/specs/<NNN>/verify.md`

【验收清单】<n>/<total> 通过
  ✅ ...
  ❌ ... (若有)
【测试】mvn test: PASS / npm lint: PASS / 手工 QA: PASS
【宪章合规复核】
  🔒 不可协商：<X>/<Y> 通过  ← 任何 ❌ 阻塞 ship
  📋 约定：<X>/<Y> 通过
【影响面复核】预期内 / 有 N 处意外
【遗留 TODO】<count>

🚪 可以 ship？
  - 回复 "可以 / 通过 / ship" → 我写 gate-3-approved，提示你跑 /ship 出 PR
  - 回复 "再改 XXX" → 退回 implement 或 plan
```

2. **用户明确肯定后**：
   - 写闸门 + 记 last-active：
     ```bash
     bash .claude/skills/dev-flow/scripts/state.sh gate-write "$NNN" 3 ship-ready
     bash .claude/skills/dev-flow/scripts/state.sh record-active "$NNN" verify
     ```
   - print 总结：
     ```
     ✅ dev-flow-verify 完成
     - 产物：.claude/specs/<NNN>/verify.md
     - gate-3-approved 已写（ship-ready）
     
     下一步：
     - 创建 PR → `/ship`（不要裸 git push 或 gh pr create）
     - PR 合并后 → `/land-and-deploy`（如适用）
     - PR 合并 + 部署确认后 → 归档：
       ```bash
       bash .claude/skills/dev-flow/scripts/state.sh archive $NNN
       ```
       会把 feature 目录移到 `.archive/`，生成 INDEX.md 行 + shipped-meta.json，并往
       宪章 evidence 写反哺信号（refresh-evidence 时浮现为候选规则）
     ```

3. **不要**自动调用 `/ship`——会话边界即闸门，PR 创建是用户的明确动作

## 退出条件

- verify.md 完整
- 所有验收标准 ✅
- 所有宪章 🔒 涉及条款 ✅（如果有 ❌ 必须解决或用户明确豁免）
- backend mode：gitnexus_detect_changes 显示改动符合预期
- 闸门 ③ 用户回复明确肯定
- 已写 `.state/gate-3-approved`

## 禁忌

- ❌ 说"应该没问题" → 没有证据等于没验证
- ❌ 在 verify 阶段才发现验收标准漏写——退回 `/dev-flow-specify` 修 spec
- ❌ 状态用 🤔/⚠️ 这种模糊符号，只用 ✅ 或 ❌
- ❌ 跳过 verify 直接 ship
- ❌ 未明确肯定就写 gate-3-approved
- ❌ 完成后自动调 `/ship`
