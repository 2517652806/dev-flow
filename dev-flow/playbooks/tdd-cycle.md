# Playbook：每个 task 的 TDD 节奏

> 被 `dev-flow-implement/SKILL.md` 的"工作步骤（每个 task）"小节引用。
> 内容完全等同分段模式 implement 期，独立这里只为减小主 SKILL.md 体积。

## Step 0 — 判断 TDD 适用性（每 task 启动时做）

读宪章 TDD 章节 + 当前 task 描述，按豁免清单判断：

| task 类型 | TDD 适用？ |
|---|---|
| 新增 service / controller / 业务逻辑 | ✅ 必须 |
| 改造已有方法的核心逻辑 | ✅ 必须（brownfield TDD：先写覆盖"改造后预期"的测试） |
| 加 `@Slf4j` 日志 / 调常量 | ❌ 豁免 |
| 配置文件改动（yml / pom） | ❌ 豁免 |
| 纯重命名（用 `gitnexus_rename`） | ❌ 豁免 |
| dependency 升级 | ❌ 豁免 |
| 删除代码 | ❌ 豁免 |
| 文档 / 注释 | ❌ 豁免 |
| 前端组件（项目无 vitest） | ❌ 豁免 TDD（走 `/qa` 兜底） |
| 前端组件（项目有 vitest） | ✅ 必须 |

把判断结果记到 tasks.md 该 task 的"TDD 标记"行（`tdd: required` / `tdd: exempt (理由)`）。

## Commit 工具

所有 dev-flow 相关 commit 必须用：

```bash
bash .claude/skills/dev-flow/scripts/commit.sh <type> <NNN> <X> "<title>"
```

- **格式只在脚本里定义**——下游 hook、verify 阶段、本 skill 都通过它间接依赖；改格式只动 `commit.sh` 的 `format_commit_msg` + `parse_commit_msg`
- **脚本自带 TDD 顺序本地校验**：feat/fix 提交时若无前置 test commit 直接拒绝，hook 退化为兜底
- **应急绕过**：`DEV_FLOW_BYPASS=1 bash .claude/skills/dev-flow/scripts/commit.sh ...`

下方步骤里出现的 commit 命令都指本脚本。

## 工作步骤（TDD-required task）

1. **更新 todo 状态**：当前 task → `in_progress`；同步在 tasks.md 标记

2. **🔴 TDD 红 — 写失败的测试**
   - 写一个测试覆盖 task 的核心预期行为
   - 跑测试命令（按 mode）：必须得到 **FAIL**
   - 把失败输出**直接写在 tasks.md 的 T<X> 段下** `#### 🔴 红阶段证据` 子段（取代旧的 tdd-log.md）：
     ```markdown
     #### 🔴 红阶段证据
     - **命令**：mvn test -Dtest=XxxTest
     - **失败片段**：
       ```
       <stack trace 或 assertion 失败片段>
       ```
     - **commit**：`test(NNN): T<X> ...` → <提交后填 hash>
     ```
   - 若测试**居然通过了** → 警告："这个测试没真正测到改造点，重写测试"
   - **提交测试**：
     ```bash
     git add <test files>
     bash .claude/skills/dev-flow/scripts/commit.sh test <NNN> <X> "<task 标题>"
     ```
   - 拿到 commit hash 后回填到 tasks.md 对应行

3. **🟢 TDD 绿 — 写最小实现**
   - 写最小代码让测试通过（不要顺手加未要求的功能 → YAGNI）
   - 跑测试命令：必须 **PASS**
   - backend mode + 项目有代码图谱工具：改前跑过 `gitnexus_impact`，改后跑 `gitnexus_detect_changes()` 确认范围
   - **提交实现**：
     ```bash
     git add <impl files>
     bash .claude/skills/dev-flow/scripts/commit.sh feat <NNN> <X> "<task 标题>"
     ```
   - 回填 tasks.md 的 `#### 🟢 绿阶段` 子段，记 commit hash

4. **🔵 TDD 重构（可选）**
   - 看测试通过的实现是否有重复 / 命名问题 / 抽象不当
   - 重构 → 跑测试 → 仍 PASS
   - **提交重构**：
     ```bash
     bash .claude/skills/dev-flow/scripts/commit.sh refactor <NNN> <X> "<重构说明>"
     ```
   - 回填 tasks.md 的 `#### 🔵 重构` 子段

5. **校验 TDD 顺序**（commit.sh 内已做、hook 兜底；这里再扫一眼直觉确认）
   - 跑 `git log --oneline | grep "T<X>"` 看顺序
   - 必须是：`test(NNN): T<X>` → `feat(NNN): T<X>` （→ 可选 `refactor(NNN): T<X>`）
   - 顺序错了（理论上 commit.sh 拦了，没拦说明用了绕过）→ 警告用户，问"接受 / 回滚 + 重做 TDD"

6. **跑全量测试**：mode 对应的测试命令（见 `playbooks/test-and-fix.md`）

7. **更新 todo 状态**：当前 task → `completed`；同步在 tasks.md 标记

8. **下一个 task**

## 工作步骤（TDD-exempt task）

1. **更新 todo 状态**：in_progress
2. **直接改代码**（跳 TDD 红绿重构）
3. **跑全量测试**：确保没破坏现有测试
4. **提交**：
   ```bash
   bash .claude/skills/dev-flow/scripts/commit.sh <type> <NNN> <X> "<task 标题>"
   # type: chore / refactor / docs / build / 视情况
   # 不用 feat（避免误以为是新功能）
   ```
5. **更新 todo 状态**：completed

> exempt 类 task 在 tasks.md 的 `**TDD**: exempt（理由）` 行记清理由，便于 verify 阶段复核。
> （旧版独立的 `tdd-log.md` 已废弃，所有 TDD 证据合并进 tasks.md 各 task 段下。）
