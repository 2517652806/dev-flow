# Backend Mode — 通用

> 通用后端开发上下文。**不绑定具体项目**。项目专属信息（路径、命令、模块名）从下列源拿：
> - `<repo>/CLAUDE.md`（如果有）
> - `.claude/specs/constitution-backend.md`（项目宪章）
> - `package.json` / `pom.xml` / `build.gradle` / `go.mod` / `requirements.txt` 等

## 启动时要做的

1. **嗅探技术栈**（参考 `phases/00-constitution.md` 的 Step 1）
2. **读 CLAUDE.md**（如存在）拿操作信息
3. **读 `.claude/specs/constitution-backend.md`**（如存在）拿约束
4. 若 constitution 不存在 → 走 Phase 0

## 主流后端栈速查

> 用来判断"在这个栈里 X 应该怎么做"。具体规则以 constitution-backend.md 为准。

### Spring Boot (Java / Kotlin)

| 信号 | 通常的实践 |
|---|---|
| `pom.xml` 含 `spring-boot-starter-web` | REST，`@RestController` |
| 有 `service/` + `service/impl/` | 接口+实现分离 |
| 有 `repository/` + `model/` | JPA |
| 有 `mapper/` + `resources/mapper/*.xml` | MyBatis |
| `@Transactional` 在 service impl | 写操作事务 |
| 测试：`@SpringBootTest` / `@DataJpaTest` / `@WebMvcTest` | 分层测试 |
| 命令：`mvn test` / `mvn spring-boot:run -Dspring-boot.run.profiles=<p>` | |

### NestJS (TypeScript)

| 信号 | 通常的实践 |
|---|---|
| `@nestjs/core` | 模块化 |
| `*.controller.ts` / `*.service.ts` / `*.module.ts` | 分层 |
| `*.dto.ts` | DTO |
| TypeORM / Prisma / Mongoose | ORM 任选 |
| 测试：`jest` + `*.spec.ts` | |
| 命令：`npm run start:dev` / `npm test` | |

### Express / Koa / Fastify (Node.js)

| 信号 | 通常的实践 |
|---|---|
| 中间件链 + router | 显式路由注册 |
| 无统一 controller 模式 | 自由度高，依赖团队约定 |
| 测试：`jest` / `mocha` + `supertest` | |
| 命令：项目自定义 `npm run ...` | |

### Django (Python)

| 信号 | 通常的实践 |
|---|---|
| `manage.py` + `settings.py` | |
| `apps/<app>/` 含 `models.py` / `views.py` / `urls.py` / `serializers.py` | DRF 模式 |
| `migrations/` | 内置迁移 |
| 测试：`python manage.py test` 或 `pytest` | |

### FastAPI (Python)

| 信号 | 通常的实践 |
|---|---|
| `fastapi` + `pydantic` | 类型驱动 |
| 路由 + dependencies | DI 内置 |
| SQLAlchemy / SQLModel | ORM |
| 测试：`pytest` + `TestClient` | |

### Gin / Echo / Fiber / Chi (Go)

| 信号 | 通常的实践 |
|---|---|
| `*.go` + `go.mod` | |
| 通常 `handler/` `service/` `repository/` | 自定义分层 |
| 测试：`go test ./...` + `*_test.go` 同包 | |

### Rails (Ruby)

| 信号 | 通常的实践 |
|---|---|
| `Gemfile` + `config/routes.rb` | 约定优先 |
| `app/controllers/` / `app/models/` | MVC |
| 测试：`bundle exec rspec` 或 `rails test` | |

### ASP.NET Core (.NET)

| 信号 | 通常的实践 |
|---|---|
| `*.csproj` + `Program.cs` | minimal API or controllers |
| `Controllers/` / `Services/` / `Repositories/` | |
| EF Core | ORM |
| 测试：`dotnet test` | |

## 通用 backend 开发模式（任何栈适用）

| 模式 | 内容 |
|---|---|
| API 分层 | 必有 controller/handler 层；service/business 层；data access 层 |
| 事务边界 | 一律在 service / business 层声明 |
| 错误处理 | 全局异常处理 / error middleware，不要每个 handler 单独处理 |
| 日志 | 结构化日志（key=value）优于 printf 风格 |
| 配置 | 环境变量 / config server，不在代码里硬编码 |
| 测试金字塔 | 单测多、集成中、E2E 少 |
| 数据库变更 | 必须可追踪可回滚（迁移脚本 / 工具） |

## 启动时必读

每次进 backend mode：

1. **读 CLAUDE.md**：拿到项目级操作信息（具体命令、关键目录、强制工具）
2. **读 `.claude/specs/constitution-backend.md`**：拿到约束（必须 / 禁止 / 标准）
3. **若有 GitNexus 或类似代码图谱工具**（看 CLAUDE.md 提及）：遵守"改动前 impact、提交前 detect_changes"的硬规则
4. **若有 db-ops 类工具**：DB 变更必须走，禁止裸 SQL

## Phase 4 implement 在 backend mode 的额外要求

- 改任何 controller / service / 持久化方法前：
  - 若项目有代码图谱工具 → 必跑影响分析
  - 否则 grep / IDE 找 caller，把影响列表写进 plan.md
- 写操作必须配单元测试（这是 dev-flow 的硬规则，不依赖具体宪章）
- 数据库变更（DDL / 索引）必须走项目约定的迁移工具

## Phase 5 测试命令推断

按检测到的栈选择：

| 栈 | 默认命令 |
|---|---|
| Spring Boot | `mvn test` 或 `./gradlew test` |
| NestJS / Node | `npm test` |
| Django | `python manage.py test` |
| FastAPI / Python | `pytest` |
| Go | `go test ./...` |
| Rails | `bundle exec rspec` 或 `rails test` |
| .NET | `dotnet test` |

具体命令以 CLAUDE.md / package.json scripts / Makefile 为准（优先级高于本表）。

## 数据库操作约定

- 优先用项目约定的迁移工具：Flyway / Liquibase / Alembic / migrate / Knex / Prisma migrate / EF migrations
- 项目无迁移工具时：DDL 文件落到 `db/migrations/` 或 `sql/` 之类目录，命名带时间戳
- 项目有 `db-ops` 类 skill（看 CLAUDE.md）→ 必须走，禁止裸 SQL

## 测试报告归档路径（dev-flow-implement / verify 用）

> implement / verify 期跑完测试要把报告 cp 到 `.claude/specs/<NNN>/test-reports/`。
> 源路径**项目特定**，不要在 SKILL.md 里硬编码。下表是常见栈的默认；项目可在 `CLAUDE.md`
> 或本 mode 文件最后加一节"项目 overrides"覆盖。

| 栈 | surefire / 测试报告源 | coverage 源（如启用） |
|---|---|---|
| Spring Boot (Maven) | `target/surefire-reports/` | `target/site/jacoco/` |
| Spring Boot 多模块 | `<module>/target/surefire-reports/` | `<module>/target/site/jacoco/` |
| Gradle | `build/test-results/test/` + `build/reports/tests/test/` | `build/reports/jacoco/test/html/` |
| NestJS / Jest | `coverage/` | `coverage/lcov-report/` |
| Django | `htmlcov/`（coverage.py） | 同左 |
| pytest | `.pytest_cache/` + `htmlcov/`（coverage.py） | `htmlcov/` |
| Go | `coverage.out`（`go test -coverprofile`） | `coverage.html`（`go tool cover -html`） |

**多模块项目**：把模块名记到该项目的 `CLAUDE.md` 或本文件底部的"项目 overrides"，避免每次让 Claude 猜。

**归档目标位置（固定，不随项目变）**：
- `.claude/specs/<NNN>/test-reports/backend/surefire/`（或 gradle/jest 改名同理）
- `.claude/specs/<NNN>/test-reports/backend/coverage/`
- `.claude/specs/<NNN>/test-reports/backend/summary.md`
- `.claude/specs/<NNN>/test-reports/history.md`

## 项目 overrides

> 项目可以覆盖上面的默认值。修改本文件这一节后，dev-flow-implement / verify 自动用新路径。

```yaml
# 示例 — 单模块 Maven：
# test_source: target/surefire-reports
# coverage_source: target/site/jacoco

# 示例 — 多模块 Maven：
# test_source: young/target/surefire-reports
# coverage_source: young/target/site/jacoco
```

未设置 → 用上方栈默认。
