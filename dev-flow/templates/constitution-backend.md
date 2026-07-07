# Backend Constitution — <项目名>

> 后端项目宪章 — **rules 部分**（精简，用于高频合规检查）
> 配套的扫描证据见 `.claude/specs/constitution-backend.evidence.md`
> 修订需独立 commit。rules 改动升 minor/major；evidence 刷新升 patch。
>
> 每条规则用 `[E*.*]` 引用 evidence 中的扫描证据（例如 `[E1.1]`）。

## 标记说明

每条规则前必须标记等级：

- 🔒 **不可协商**（Non-negotiable）：违反等于流水线 RED ALERT，闸门 ② 红字提示，必须改方案或修订宪章；不接受会话临时豁免
- 📋 **约定**（Convention）：违反等于 yellow warning，闸门 ② 警告提示，可在 spec.md 申请单次豁免

判断标准：**风险高（安全/数据/可恢复性）→ 🔒；风格/命名/组织 → 📋**。把每一条都标 🔒 会让闸门失去意义。

---

## 第零章 — 简单性原则 (Simplicity First) 🔒

> 任何项目都适用的核心原则。不需要从代码逆向工程，直接生效。

1. 🔒 **YAGNI**：只实现 spec.md 明确要求的功能。任何"顺便做一下"、"以后可能用得到"的代码不进 PR
2. 🔒 **反范围蔓延**：Phase 4 implement 期间发现新需求 → 暂停、开新 feature，不就地扩大本 feature
3. 🔒 **标准库 / 项目既有方案优先**：能用标准库 / 项目既有工具就不引新依赖；引新依赖必须在 plan.md 列原因和替代方案
4. 📋 **反过度抽象**：≤3 处重复就不要急着抽函数 / 接口；先让重复存在，第 4 处再抽

## 元信息

- **项目**：<repo / 模块名>
- **检测到的技术栈**：<例如 Spring Boot 2.5 + Java 8 + JPA + MyBatis>
- **建立日期**：YYYY-MM-DD
- **最近修订**：YYYY-MM-DD
- **版本**：1.0.0

## 第一章 — 分层与边界

> 看实际目录结构和调用关系填。常见模式：controller → service → repository / mapper。
> 建议标记：分层 / 跳层禁止 → 🔒；接口实现分离 / 包组织 → 📋

1. 🔒 **分层结构**：<列出本项目的实际分层>
   > 证据：<目录截图或主要类示例>
2. 🔒 **跳层规则**：<是否禁止 controller 直调 repo>
   > 证据：<grep 验证>
3. 📋 **接口与实现分离**：<是否强制 service 接口 + impl 模式>
   > 证据：<目录结构>
4. 📋 **包/模块组织**：<按业务模块 vs 按技术分层>

## 第二章 — 响应与契约

> 建议标记：响应包装 / 错误码 → 🔒（影响前端解析）；命名 / 版本 → 📋

1. 🔒 **API 响应包装类**：<JsonData / R / ApiResponse / 裸 ResponseEntity / GraphQL types>
   > 证据：<grep 命中数 + 比例>
2. 🔒 **错误码规范**：<枚举 / 字符串常量 / HTTP status 直接用>
3. 📋 **字段命名**：<camelCase / snake_case，是否前后端一致>
4. 📋 **DTO / VO 分离**：<是否区分入参 dto 与出参 vo>
5. 📋 **API 版本管理**：<URI 版本 / header 版本 / 无版本>

## 第三章 — 持久化

> 建议标记：ddl-auto / schema 变更工具 / 事务边界 → 🔒（错了砸库）；N+1 / 共存策略 → 📋

1. 🔒 **ORM 选型与边界**：<JPA / MyBatis / Hibernate / Spring Data JDBC / TypeORM / Prisma / GORM>
   > 证据：<依赖 + 主要使用模式>
2. 📋 **JPA / MyBatis 共存策略**（如适用）：<JPA 用于什么、MyBatis 用于什么>
3. 🔒 **schema 变更方式**：<Flyway / Liquibase / 手动 / db-ops skill>
4. 🔒 **`ddl-auto` 设置**：<none / validate / update — 必须明确禁止哪些值>
5. 📋 **N+1 防范**：<fetch join / @EntityGraph / batch fetch>
6. 🔒 **事务边界**：<在哪一层用 @Transactional / 默认传播>

## 第四章 — 测试

> 建议标记：覆盖底线 / TDD 流程 / 外部集成 mock → 🔒；命名 / 数据组织 → 📋

1. 🔒 **覆盖底线**：<例如写操作必须有单测 / 整体覆盖率 ≥ X%>
   > 证据：<src/test 目录结构 + 覆盖率报告>

2. 🔒 **TDD 流程强制**：新增代码 / 非纯重命名的改造，必须遵循：
   - 测试 commit **先于**实现 commit（git log 校验）
   - 测试 commit 的 message 前缀：`test(<NNN>): T<task>`
   - 实现 commit 的 message 前缀：`feat(<NNN>): T<task>` / `fix(<NNN>): T<task>`
   - 第一版测试**必须真正失败过**（红→绿→重构）：执行流程是
     1. 先写测试 → 跑 `<测试命令>` 应得 FAIL
     2. 提交测试 `git commit -m "test(<NNN>): T<X> <标题>"`
     3. 写最小实现 → 跑 `<测试命令>` 应得 PASS
     4. 提交实现 `git commit -m "feat(<NNN>): T<X> <标题>"`
     5. 必要时重构 → 再跑 `<测试命令>` 仍 PASS → 提交 `refactor(<NNN>): T<X> ...`
   - **豁免清单**（不需要 TDD）：纯重命名 / 配置文件改动 / 文档 / dependency 升级 / 删除代码 / `.md` 文件改动
   - `dev-flow-implement` skill 在 Step 5 / 提交前校验 git log 顺序，违反则警告

3. 📋 **测试命名约定**：<*Test / *Spec / *_test.go>
4. 📋 **单测 vs 集成测试**：<比例、用什么 profile、是否需要 TestContainers>
5. 🔒 **外部集成处理**：<必须 mock 的服务清单>
6. 📋 **测试数据**：<fixture / factory / SQL dump>

## 第五章 — 安全与限流

> 建议标记：**全章基本都是 🔒**（安全无小事）

1. 🔒 **鉴权方案**：<JWT / Session / OAuth2 / 自定义 interceptor>
2. 🔒 **限流注解 / 中间件**：<@RateLimit / 网关层>
3. 🔒 **敏感字段屏蔽**：<日志 / 序列化层屏蔽规则>
4. 🔒 **权限模型**：<RBAC / ABAC / 注解 + AOP>
5. **CSRF / XSS 防护**：<框架默认 / 自定义>

## 第六章 — 性能

> 建议标记：基本 📋；除非有 SLA 合规要求 → 🔒

1. 📋 **响应时间基线**：<P95 < ?ms — 项目实际有的指标>
2. 📋 **批处理大小上限**：<导出 / 推送 / 异步任务的批 size>
3. 📋 **缓存策略**：<本地缓存 + 分布式缓存的边界>
4. 📋 **异步执行**：<@Async / message queue / 何时用>

## 第七章 — 工具强制（如有）

> 建议标记：**强制工具违反 = 流水线失信**，全部 🔒

1. 📋 **代码质量门禁**：<SonarQube / Checkstyle / SpotBugs / 是否在 CI 阻断>
2. 🔒 **影响面分析**（如项目有 GitNexus / 类似工具）：<改动前必须跑 ...>
3. 🔒 **数据库变更工具**：<必须走 ... skill / DMS / Bytebase>
4. 🔒 **PR 流程工具**：<必须走 /ship skill / 必须用 PR 模板>

## 第八章 — 命名与风格

> 建议标记：基本都是 📋（违反不致命）；commit / 分支命名 📋 但执行严格

1. 📋 **包 / 模块命名**：<规则>
2. 📋 **类命名后缀**：<Controller / Service / Repository / Mapper / Util>
3. 📋 **常量命名**：<UPPER_SNAKE_CASE>
4. 📋 **commit message**：<格式约定，例如 `<type>(<scope>): <subject>`>
5. 📋 **分支命名**：<feature/<id>-<slug> / fix/<...>>

## 第九章 — 配置与环境

> 建议标记：敏感配置管理 🔒（一旦泄露后果严重）；其他 📋

1. 📋 **Profile / 环境命名**：<dev / test / staging / prod>
2. 📋 **配置文件位置**：<application-{profile}.yml / .env.<env> / 配置中心>
3. 🔒 **敏感配置管理**：<vault / encrypted env / 不进 git>
4. 📋 **日志框架**：<slf4j+logback / log4j2 / structured logging>

## 第十章 — Dev-flow 流程强制

> 注意：在没有启用 `hooks/gate-enforcement.example.sh` 时，下列规则是 advisory（LLM 默认会顺从用户"跳过"指令）。要硬强制必须配 hook。

1. 📋 **任何 feature 走 dev-flow 完整流水线**（特殊小改可在 spec.md 标注豁免）
2. 📋 **闸门 ⓪ / ① / ② / ③ 经过用户明确确认**（不是 silent 通过）
3. 🔒 **每过一个闸门必须写 `.state/gate-N-approved` 文件**——不要伪造
4. 📋 **Phase 7 verify 不可跳过**（advisory；hook 可强制）
5. 📋 **宪章修订规则**：独立 commit，version 按 major/minor/patch

**真正硬强制（启 hook 后生效）**：见 `.claude/skills/dev-flow/hooks/gate-enforcement.example.sh`

## 例外条款

> Phase 0 逆向工程时发现的不一致项 / 用户明确批准的豁免。
> 🔒 规则的豁免必须有"跟踪 issue"且记录最迟修复期限；📋 规则的豁免可仅记原因。

- <例：5 个 swagger 接口未用 JsonData 包装（违反 🔒 第二章 第 1 条），本期保留，跟踪 #123，2026-Q3 前清理>
- <例：legacy XxxController 系列暂不强制接口+impl 分离（违反 📋 第一章 第 3 条），技术债>

---

## 治理 (Governance)

> 借鉴 spec-kit 治理章节 + issue2md 项目宪法实践。

### 优先级（冲突时按此顺序判定）

```
1. 本宪章 🔒 条款       ← 最高优先级，不接受会话级覆盖
2. 本宪章 📋 条款       ← 高，但可在 spec.md 申请单次豁免
3. CLAUDE.md            ← 操作信息，与宪章冲突时宪章赢
4. 当前会话指令          ← 与宪章冲突的会话指令应被拒绝并解释
5. AI 默认行为 / 训练偏好  ← 最低
```

### 违反处置

- 🔒 违反 → 流水线 RED ALERT，**必须**做以下之一：
  1. 改方案让其合规
  2. 修订宪章（独立 commit，走 `/dev-flow constitution`）
  3. 写"例外条款"并附跟踪 issue + 最迟修复期限（仅当不可立即合规时）
- 📋 违反 → yellow warning，可在 spec.md 的"宪章豁免"章节申请单次豁免；连续 ≥ 3 次同条违反 → 提示修订宪章或降级为非约束

### 修订宪章

- 修订**必须独立 commit**：`chore: amend backend constitution v<old> → v<new> — <原因>`
- 不允许混在 feature commit 里偷偷改
- 版本号：**major**=删条款 / 颠覆性改 / 改 🔒↔📋；**minor**=新增条款；**patch**=措辞 / 补证据

### 宪章在会话中的可见性

宪章必须在每次 Claude 会话启动时可见。两种推荐做法（Phase 0 完成后自动建议）：

1. **在项目 CLAUDE.md 顶部加 `@` 导入**：
   ```
   @.claude/specs/constitution-backend.md
   ```
2. **在 CLAUDE.md 加 AI 触发器段**（见 Phase 0 Step 6 的建议模板）

## 修订记录

| 日期 | 版本 | 改动 | 原因 |
|---|---|---|---|
| YYYY-MM-DD | 1.0.0 | 建立 | 代码逆向工程 + 用户审阅 |
