# Playbook：测试 + 修复循环（Phase 5+6 合并）

> 被 `dev-flow-implement/SKILL.md` 的"测试 + 修复循环"小节引用。

每个 task 走完 TDD 红绿重构后，要保证项目层面的测试套件**全过**。

## 智能跑测试（implement 期推荐）

implement 期不需要每次都跑全量。**优先用 plan.md 的"测试影响"表里的智能跑命令**：

```bash
# 例：plan.md 列出受影响的测试 = XxxServiceImplTest, XxxControllerTest, NewYyyTest
mvn test -Dtest='XxxServiceImplTest,XxxControllerTest,NewYyyTest'
```

加速 5-10×（大项目尤其明显）。

**何时仍要跑全量**：
- 每完成 ≥3 个 task 后跑一次全量做"健康检查"
- 改了被多处引用的核心 symbol（gitnexus_impact 显示 HIGH 风险）
- Phase 7 verify 阶段必须跑全量

## 全量跑测试（必跑场景）

按 mode 选命令：
- Backend Spring Boot：`mvn test`
- Backend NestJS：`npm test`
- Backend Django：`python manage.py test`
- Backend FastAPI：`pytest`
- Backend Go：`go test ./...`
- Frontend：`npm run lint` + `npm run build:test`（编译过 = 无 TS 错）

具体以 `CLAUDE.md` / `package.json` scripts / `Makefile` 为准。

## 测试报告归档

每次跑测试后（智能或全量），**必须**把生成的标准报告归档到 feature 目录：

```
.claude/specs/<NNN>/test-reports/
├── backend/
│   ├── surefire/      # 测试 XML / TXT
│   ├── coverage/      # 覆盖率 HTML（jacoco / istanbul 等）
│   └── summary.md     # 自动生成
├── frontend/
│   ├── coverage/
│   ├── e2e/           # playwright / cypress 报告
│   └── summary.md
└── history.md         # 每次跑测试追加一行
```

**源路径不在本文件硬编码**——读 `.claude/skills/dev-flow/modes/<mode>.md` 的"测试报告归档路径"表拿默认；项目可在该 mode 文件底部的"项目 overrides"覆盖。

伪代码：

```bash
TEST_SRC="<根据 mode + 项目 overrides>"        # 如 target/surefire-reports
COVERAGE_SRC="<根据 mode + 项目 overrides>"    # 如 target/site/jacoco

mkdir -p .claude/specs/<NNN>/test-reports/backend
[ -d "$TEST_SRC" ] && cp -r "$TEST_SRC" .claude/specs/<NNN>/test-reports/backend/surefire
[ -d "$COVERAGE_SRC" ] && cp -r "$COVERAGE_SRC" .claude/specs/<NNN>/test-reports/backend/coverage
```

frontend 同理。

## summary.md 格式

```markdown
# Backend Test Summary

## <YYYY-MM-DD HH:MM>
- 命令：`mvn test -Dtest='...'`（智能）/ `mvn test`（全量）
- 总数：156
- 通过：154
- 失败：0
- 跳过：2
- 行覆盖率：68.2%
- 分支覆盖率：54.1%
- 详细：[surefire/](surefire/) | [coverage/index.html](coverage/index.html)
```

## history.md 格式（趋势追踪）

```markdown
| 日期 | 跑法 | 总 / 过 / 败 | 覆盖率 | feature task |
|---|---|---|---|---|
| 2026-05-13 14:00 | 智能（3 测试） | 3/3/0 | — | T002 完成 |
| 2026-05-13 15:30 | 全量 | 156/154/0 | 68.2% | T005 后健康检查 |
```

## 覆盖率工具启用（项目未装时的建议）

若 backend `pom.xml` 没装 jacoco / 前端没装 coverage：
- 不强制本期启用（避免范围蔓延）
- 但在 verify.md 的"遗留 TODO"加一条建议
- 后续开独立 feature 启用

## 修复循环（失败处理）

测试失败 → 进入修复循环：

1. **采集失败证据**（stack trace / 日志）
2. **调用 `superpowers:systematic-debugging`**（Iron Law：先找根因再修）
3. backend mode 加成：用 `gitnexus_query` + `gitnexus_context` 辅助找根因
4. **修复后用脚本提交**：
   ```bash
   bash .claude/skills/dev-flow/scripts/commit.sh fix <NNN> <X> "<根因一句话>"
   ```
5. **把根因 + 修复信息 append 到 tasks.md 的 T<X> 段下** `#### 🔧 修复` 子段（取代旧的 debug-log.md）：
   ```markdown
   #### 🔧 修复
   - <时间戳> — <错误简述>
     - **根因**：...
     - **修复**：fix(NNN): T<X> ... → <hash>
     - **预防**：<是否需要新增测试 / 改 plan>
   ```
   多次修复在同一 task 下追加多行（每行一条 `<时间戳>` 记录）。
6. **回到 Step 1 重跑全量测试**

**循环上限**：同一个失败 ≥ 3 次 systematic-debugging 仍未修复 → 暂停问用户，列出试过的假设；不要无限循环。

> 旧版独立的 `debug-log.md` 已废弃，所有修复历史合并进 tasks.md 各 task 段下，便于 verify 阶段对照 task 复核。
