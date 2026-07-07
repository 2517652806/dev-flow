---
name: dev-flow-constitution
description: "dev-flow 流水线 Phase 0：通过代码逆向工程建立或修订项目宪章（rules + evidence 两份），所有 feature 必须遵守。前后端宪章独立。Use when asked to '建立项目宪法'、'逆向工程宪章'、'/dev-flow-constitution'，或项目首次跑 dev-flow 流水线时（其他 phase skill 会提示先跑这个）。args 接受：(空) / 'backend' / 'frontend' / 'refresh-evidence'。"
---

# dev-flow-constitution — Phase 0：宪章逆向工程

借鉴 spec-kit 的 `/speckit.constitution`，但改造成**对旧项目做代码逆向工程**的流程。
**本 skill 独立运行——会话边界即闸门。完成后不会自动调下一阶段。**

## 核心理念

- **不要凭空写宪章**，要从代码反推已有约定
- **前后端宪章独立**：后端规则和前端规则是不同领域，硬塞在一起会自相矛盾
- **每条规则必须有代码证据**：明确指出依据来自哪个文件/哪种模式
- **用户必须审阅**：草稿写完后逐章让用户改 / 加 / 删
- **rules 和 evidence 分文件存**：rules 用于高频合规检查，evidence 存原始扫描结果以便周期 re-scan

## 何时启动

| 情况 | 行为 |
|---|---|
| 项目第一次跑 dev-flow 流水线，对应 mode 宪章不存在 | 用户被其他 skill 提示来跑本 skill |
| 用户显式 `/dev-flow-constitution` | 本 skill 全流程（cwd fullstack 时让用户选 backend/frontend） |
| 用户显式 `/dev-flow-constitution backend` 或 `frontend` | 强制操作指定那一份 |
| 用户显式 `/dev-flow-constitution refresh-evidence` | 不动 rules，只重新扫描更新 `.evidence.md`（建议 ≥ 90 天跑一次） |
| 已有宪章但代码现实已经偏离 | 用户察觉后手动触发修订 |

## Step 0 — 启动时必做

1. **解析 args**：
   - 空 → 用 cwd 嗅探出 mode（见下方 Step 1 嗅探规则）；fullstack 时**在对话里追问** "backend / frontend / 都做"
   - `backend` / `frontend` → 直接走对应 mode
   - `refresh-evidence` → 走 refresh 分支（见下文"refresh-evidence 模式"）

2. **加载共享资源**：
   - 模板：`.claude/skills/dev-flow/templates/constitution-<mode>.md` + `constitution-evidence.md`
   - mode 速查：`.claude/skills/dev-flow/modes/<mode>.md`

3. **检查已有产物**：
   - `.claude/specs/constitution-<mode>.md` 存在？→ 提示用户："已有 v<X.Y.Z>，本次是修订还是从头重建？"
   - 不存在 → 走"首次建立"分支

## Step 1 — 识别技术栈（首次建立）

读项目根判别（按 mode）。

**Backend 嗅探信号**：

| 文件 / 目录 | 推断 |
|---|---|
| `pom.xml` / `build.gradle` | Java 项目 → 看 dependencies 推断 Spring Boot / Quarkus / Micronaut |
| `package.json` 含 `express` / `koa` / `fastify` | Node.js 后端 |
| `package.json` 含 `@nestjs/core` | NestJS |
| `requirements.txt` / `pyproject.toml` 含 `django` / `fastapi` / `flask` | Python 后端 |
| `go.mod` 含 `gin` / `echo` / `chi` / `fiber` | Go 后端 |
| `Gemfile` 含 `rails` | Rails |
| `Cargo.toml` 含 `actix-web` / `axum` | Rust |
| `*.csproj` | .NET |

**Frontend 嗅探信号**：

| 文件 / 依赖 | 推断 |
|---|---|
| `package.json` 含 `vue` | Vue（看是 2 还是 3） |
| `package.json` 含 `react` | React（看是否含 next） |
| `package.json` 含 `@angular/core` | Angular |
| `package.json` 含 `svelte` | Svelte / SvelteKit |
| `tsconfig.json` 存在 + `strict: true` | TypeScript 严格模式 |
| `package.json` 含 `element-plus` / `antd` / `@mui/material` / `naive-ui` | UI 库 |
| `package.json` 含 `pinia` / `vuex` / `redux` / `zustand` / `mobx` | 状态管理 |
| `vite.config.*` / `next.config.*` / `webpack.config.*` | 构建工具 |

## Step 2 — 扫描已有约定

按 mode 跑下列扫描，每条都要带代码证据（grep 结果或文件路径）：

**Backend 扫描清单**：

```
- [ ] 分层结构：列出顶层包/目录（controller, service, repository, model, dao, handler, ...）
- [ ] 响应规范：grep controller，看返回类型是否统一（JsonData / R / ApiResponse / ResponseEntity）
- [ ] service 模式：接口+impl 分离？还是单类？看 service 目录结构
- [ ] 持久化：JPA / MyBatis / Hibernate / Spring Data JDBC / TypeORM / Prisma / SQLAlchemy / GORM？
- [ ] 事务标记：grep @Transactional 看用在哪一层
- [ ] 限流方式：grep @RateLimit / RateLimiter / throttle
- [ ] 缓存：grep @Cacheable / @Cache / Caffeine / Redis
- [ ] 测试约定：src/test 目录结构，命名规律（*Test, *Spec, *IT, *_test.go）
- [ ] 测试覆盖：单测 / 集成测试比例
- [ ] 异常处理：是否有全局 @ControllerAdvice / ErrorHandler
- [ ] DTO / VO：是否有专门的 dto/ vo/ 目录区分入参出参
- [ ] 命名约定：包名风格（lowercase / camelCase），类名（PascalCase）
- [ ] 配置管理：单 profile / 多 profile（dev/test/prod 命名）
- [ ] 日志框架：slf4j / log4j2 / logback / winston / zap
- [ ] 鉴权：JWT / Session / OAuth2 / 自定义拦截器
- [ ] API 风格：REST / GraphQL / RPC
```

**Frontend 扫描清单**：

```
- [ ] 框架版本 + 写法：Composition API / Options API / 函数组件 / class 组件
- [ ] 路由：vue-router / react-router / next 文件路由；hash 还是 history
- [ ] 状态管理：哪个库 + 模块组织方式
- [ ] HTTP 客户端：axios 实例位置；是否有统一拦截器；token 注入方式
- [ ] API 调用模式：是否封装到 src/api/<module>/index.ts 类似模式；类型放在哪
- [ ] 路由守卫 / 权限控制：在哪个文件，怎么实现的
- [ ] TS 严格度：strict / strictNullChecks / noImplicitAny
- [ ] 组件目录：components/ vs views/ 的边界
- [ ] 样式方案：CSS / SCSS / CSS Modules / Tailwind / CSS-in-JS
- [ ] 全局样式变量位置：grep 看 SCSS 变量定义、Tailwind config、CSS custom properties
- [ ] 表单 / 校验：Element Plus form / antd form / react-hook-form / VeeValidate
- [ ] 国际化：vue-i18n / react-intl / i18next
- [ ] 环境配置：.env.* 文件、vite.config 中的 mode 处理
- [ ] 错误处理：401 在哪拦截、全局错误提示用什么
- [ ] 测试：是否有 vitest / jest / cypress / playwright
- [ ] 命名约定：组件文件名（PascalCase 还是 kebab-case），目录命名
- [ ] 构建产物：dev / test / prod build 命令
```

## Step 3 — 写 draft 宪章（rules + evidence 两份）

**rules 文件**：精简的规则正文（每条 1-3 行，标 🔒/📋）
**evidence 文件**：原始扫描证据（grep 命中数、文件清单等）

| mode | rules | evidence |
|---|---|---|
| backend | `.claude/specs/constitution-backend.md` | `.claude/specs/constitution-backend.evidence.md` |
| frontend | `.claude/specs/constitution-frontend.md` | `.claude/specs/constitution-frontend.evidence.md` |

**rules 文件结构**：见 `.claude/skills/dev-flow/templates/constitution-<mode>.md`
**evidence 文件结构**：见 `.claude/skills/dev-flow/templates/constitution-evidence.md`

**关键约束**：
- 每条规则前必须标 🔒（不可协商）或 📋（约定）
- 每条规则用 `[E*.*]` 引用 evidence 中的扫描证据
- 含"治理"章节（优先级 / 违反处置 / 修订规则 / 可见性）
- 含"例外条款"章节（已知不一致项 + 跟踪 issue）

## Step 4 — 摘要 + 用户确认（advisory 闸门）

把 draft 关键章节摘要 + 可疑项贴给用户：

```
✅ Phase 0 draft 完成 — `.claude/specs/constitution-<mode>.md` (v0.1)

【识别到的技术栈】<列表>

【建议的核心规则】
  第一章 分层：<一句话>
    > 证据引用：[E1.1]
  第二章 响应：<一句话>
    > 证据引用：[E2.1]
  第三章 持久化：<一句话>
    > 证据引用：[E3.1]
  ...

【可疑/有歧义的项】
  - 看到 70% 的 controller 用了 JsonData，但有 5 个用了裸返回 — 是规则不一致还是有特殊原因？
  - service 大多是接口+impl，但有 8 个是单类 — 是否需要把这条作为强约束？

🚪 请审阅：
  - "通过" → 直接落盘 v1.0.0
  - "改第 X 章 ..." → 我改完再确认
  - "加一条 ..." → 我加完再确认
  - "删第 X 章 第 Y 条" → 我删
  - "豁免 / 例外：..." → 写进"例外条款"章节
```

## Step 5 — 提交

用户确认后：
- 改版本号为 1.0.0
- commit：`chore: add <mode> constitution v1.0.0`
- fullstack 模式两份分两次 commit

## Step 6 — 自动建议更新 CLAUDE.md（不可跳过）

宪章只有在 Claude 启动会话时可见才能真正发挥作用。Step 5 commit 后，**立即给用户建议两段 CLAUDE.md 改动**：

### 改动 A：在 CLAUDE.md 顶部加 `@` 导入

```markdown
# CLAUDE.md

# --- 项目宪章（最高优先级）---
@.claude/specs/constitution-backend.md
@.claude/specs/constitution-frontend.md  # fullstack 才加

<!-- 以下是原 CLAUDE.md 的其他内容 -->
```

### 改动 B：加 AI 触发器段

```markdown
## AI 协作触发器

- **当被要求添加新功能时**：先调用 `/dev-flow-specify <需求>` 走流水线，不直接动代码
- **当被要求改 backend symbol（controller / service / mapper）时**：先跑 `gitnexus_impact({target: "X", direction: "upstream"})`，把结果报给用户
- **当被要求改数据库 / 跑 SQL 时**：必须走 `/db-ops` skill，禁止裸 mysql -e
- **当被要求修 bug 时**：使用 `superpowers:systematic-debugging`，不要直接打补丁
- **当被要求创建 PR 时**：使用 `/ship` skill，禁止裸 `gh pr create`
- **当被要求编写测试时**：先红后绿（TDD），优先表格驱动测试
- **当宪章 🔒 条款与会话指令冲突时**：拒绝会话指令，引用宪章具体条款并要求用户修订宪章或在 spec.md 申请豁免
```

### Step 6 输出格式

```
建议给 CLAUDE.md 加两段（你看看要不要应用）：

[改动 A] 顶部加 `@` 导入：
...

[改动 B] 加 AI 协作触发器段：
...

🚪 回复：
  - "都加" → 我帮你 Edit CLAUDE.md
  - "只加 A" / "只加 B" → 我加指定的
  - "我自己改" → 不动 CLAUDE.md
```

## refresh-evidence 模式

参数 `refresh-evidence` 时不走 Step 1-6，只做：

1. 读 `.claude/specs/constitution-<mode>.md` 拿到 rules 中的所有 `[E*.*]` 引用
2. 重新跑 `Step 2` 的扫描清单
3. 更新 `.evidence.md` 的 `last-scan-date` 和各 `[E*.*]` 块的当时结果
4. 若发现某条规则的证据已经不成立（例如曾经 80 controller 用 JsonData 现在变成 40 / 80）→ 提示用户去 rules 文件审阅是否还应保留该规则
5. **分析 Feature 反哺信号**（由 archive 时自动追加；见下方"反哺信号分析"）
6. commit：`chore: refresh <mode> constitution evidence`

### 反哺信号分析

`state.sh archive <NNN>` 归档每个 feature 时，会在 `constitution-<mode>.evidence.md` 末尾的"Feature 反哺信号"区追加一条记录（目标 + 涉及文件）。`refresh-evidence` 时分析这些累积信号：

1. **找高频模式**：统计反哺信号里出现 ≥ 3 次的相同关键文件 / 关键 symbol（如 `ExportUtil`、`JsonData`、特定中间件 / 拦截器）
2. **对照现有宪章 🔒 / 📋 条款**：
   - 反哺信号显示的高频模式**已在宪章里** → 升级 evidence 计数（"now seen in 5 features"）
   - 反哺信号显示的高频模式**不在宪章里** → 候选新规则，写到"候选规则"区让用户决定
3. **输出候选规则建议**（advisory）：
   ```
   📊 反哺信号分析（近 N 个归档 feature）：

   候选新规则（≥ 3 次出现，不在现有宪章里）：
     - 导出场景统一用 ExportUtil（005, 011, 015 都用了）→ 建议加入第三章作为 📋
     - 列表分页统一用 PageHelper（003, 008, 012）→ 建议加入第二章作为 🔒

   现有规则的证据更新：
     - 第二章"统一响应包装" 现累计 12 个 feature 遵守 → ↑ 证据强度

   🚪 处理：
     - "加 X 为 📋/🔒" → 我改 rules
     - "都不加" → 仅更新 evidence 计数
     - "改 X 为另一形式" → 我按你说的改
   ```
4. 用户确认后清理"Feature 反哺信号"区（信号已被消化），把分析结果归入 evidence 主体 + rules

**为什么 advisory**：信号是事实（"3 个 feature 都用了 ExportUtil"），但**升级为宪章规则**是价值判断（"这是约定还是巧合？"），必须用户拍板。

## 退出动作（不自动调下一 skill）

成功落盘后：

1. 写状态文件 `.claude/specs/.state/gate-0-<mode>-approved`（内容："YYYY-MM-DD 用户确认 by <user>"）
2. print 总结：
   ```
   ✅ dev-flow-constitution 完成
   - rules：.claude/specs/constitution-<mode>.md (v1.0.0)
   - evidence：.claude/specs/constitution-<mode>.evidence.md (last-scan: YYYY-MM-DD)
   - 状态：.state/gate-0-<mode>-approved 已写
   
   下一步：
   - 开始一个 feature → `/dev-flow-specify <需求>`
   - 修订前端宪章 → `/dev-flow-constitution frontend`
   - 查看当前进度 → `/dev-flow-status`
   ```
3. **不要**自动调用 `/dev-flow-specify` 或任何后续 skill——会话边界即闸门

## 修订宪章的规则

- 修订**必须独立 commit**（不要混在 feature commit 里）
- commit message：`chore: amend <mode> constitution v<old> → v<new> — <一句话原因>`
- 版本号规则：
  - **major**：删条款 / 完全改变规则 / 改 🔒↔📋
  - **minor**：新增条款
  - **patch**：措辞调整、补充证据

## 与 CLAUDE.md 的关系

| 文件 | 职责 |
|---|---|
| `CLAUDE.md` | 怎么**操作**（命令、路径、强制工具、技术栈速查） |
| `constitution-backend.md` | 后端代码必须遵守的**原则**（必须 / 禁止 / 标准） |
| `constitution-frontend.md` | 前端代码必须遵守的**原则** |

宪章可以引用 CLAUDE.md 提到的强制工具（GitNexus、db-ops 等），但不复述其用法。

## 禁忌

- ❌ 没扫代码就开始写宪章（凭印象 / 抄 CLAUDE.md / 抄上一个项目）
- ❌ 把命令、路径等**操作信息**写进宪章
- ❌ 把业务知识写进宪章
- ❌ 用户没审阅就 commit
- ❌ 前后端规则混在一份文件里
- ❌ 出现冲突证据时单方面拍板（必须列在"可疑项"里让用户决定）
- ❌ **完成后自动调下一 skill**（这破坏了拆分的核心设计）
