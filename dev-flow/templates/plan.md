# Plan — <NNN-feature-name>

> Phase 2 产物。Spec 决定 what，Plan 决定 how。

## 元信息

- **基于 Spec**：`.claude/specs/<NNN>/spec.md`（版本：<git hash 或日期>）
- **Mode**：backend / frontend / fullstack
- **创建日期**：YYYY-MM-DD

## 架构选型（一句话）

<核心技术决定，例如"前端在 X 模块加导出按钮，后端用 EasyExcel 流式输出">

## 影响面

### 要修改的文件

| 文件 | 改什么 |
|---|---|
| `young/src/main/java/.../XxxController.java` | 加 export endpoint |
| `young/src/main/resources/mapper/XxxMapper.xml` | 加分页查询 |

### 要新增的文件

| 文件 | 用途 |
|---|---|
| `young/src/main/java/.../XxxExportService.java` | Excel 导出逻辑 |

### Symbol 影响分析（backend mode 必填）

| Symbol | gitnexus_impact direction=upstream | Risk | 处理 |
|---|---|---|---|
| `XxxService.foo` | 5 个 caller（其中 3 个 d=1） | MEDIUM | 保持签名兼容 |
| `YyyMapper.bar` | 1 个 d=1 caller | LOW | 直接改 |

> ⚠️ 如有 HIGH/CRITICAL，闸门 ② 必须红字提示用户

### 测试影响（必填）

> 列出本方案改动可能让哪些**现有测试**挂掉。由 `gitnexus_impact` 反推 + 过滤出 `*Test.java` / `*Spec.ts` 的 caller。
> implement 期可用此清单做"智能跑测试"加速迭代；verify 期跑全量。

| 受影响测试 | 触发原因 | 验证方式 |
|---|---|---|
| `XxxServiceImplTest.testFoo` | 修改 `XxxService.foo` 签名 | `mvn test -Dtest=XxxServiceImplTest#testFoo` |
| `XxxControllerTest.testEndpoint` | 修改返回字段 | `mvn test -Dtest=XxxControllerTest#testEndpoint` |
| `T002 新增的测试`（本 feature） | 新增 | `mvn test -Dtest=NewYyyTest` |

**智能跑测试命令**（implement 期用）：
```bash
# Backend
mvn test -Dtest='XxxServiceImplTest,XxxControllerTest,NewYyyTest'
# Frontend
npm test -- src/components/Xxx.spec.ts src/utils/yyy.spec.ts
```

### 数据影响（涉及 DDL / 字段改动时必填）

> 改字段 / 加表时列出**所有引用方**，避免漏改。
> 工具：grep 项目里的 mapper XML、JPA `@Column` `@Table`、TS 类型定义。

| DB 对象 | 改动 | 引用方（mapper XML） | 引用方（JPA / 实体） | 引用方（前端类型） |
|---|---|---|---|---|
| `consume_table.export_status` | 新增列 | `ConsumeTableMapper.xml` 的 selectByCondition | `ConsumeTableModel.java` | `src/api/consumeTable/type.ts: ConsumeTable` |
| `consume_table` | 加索引 idx_export_status | — | — | — |

**迁移脚本**（实际执行走 `db-ops` skill）：
```sql
ALTER TABLE consume_table ADD COLUMN export_status VARCHAR(20) DEFAULT NULL;
ALTER TABLE consume_table ADD INDEX idx_export_status (export_status);
```

**回滚脚本**：
```sql
ALTER TABLE consume_table DROP INDEX idx_export_status;
ALTER TABLE consume_table DROP COLUMN export_status;
```

### 跨端影响（fullstack feature / 改 backend API 时必填）

> 改后端 API（路径 / 请求 / 响应字段）时，列出**所有前端调用方**。
> 工具：grep 前端 `src/api/` 和 `src/views/` 看哪里调用了该 endpoint。

| 后端改动 | 前端文件 | 前端函数 | 影响 |
|---|---|---|---|
| `POST /api/consumeTable/export` 响应加 `taskId` 字段 | `src/api/consumeTable/index.ts` | `reqExportConsumeTable` | 类型 `ExportResponse` 需加 `taskId` |
| `POST /api/consumeTable/export` 响应加 `taskId` 字段 | `src/api/consumeTable/type.ts` | — | 更新 `ExportResponse` interface |
| `POST /api/consumeTable/export` 响应加 `taskId` 字段 | `src/views/consumeTable/ExportButton.vue` | `handleExport` | 用 `taskId` 轮询进度 |

> 仅 backend 改动不影响 API 契约时（例如纯重构 service 内部逻辑），本表填 "无跨端影响"。

## 宪章合规

> **强约束**：本表必须包含 `constitution-<mode>.md` 中**所有 🔒 条款**，不允许省略。
> 不涉及的也要列 + 写 "N/A + 一句理由"。📋 条款可选列。
> Fullstack 项目两份合规表（backend + frontend）都要做。

### 检查清单（写 plan 前先跑）

```bash
# 数 🔒 条款总数（应该 = 合规表行数）
grep -cE '^\s*[0-9]+\.\s*🔒' .claude/specs/constitution-backend.md
```

### 合规表（backend 示例）

| # | 章 / 条 | 规则摘要 | 涉及 | 满足方式 / N/A 理由 |
|---|---|---|---|---|
| 1 | 第零章 #1 | 🔒 YAGNI | ✅ | 本方案严格按 spec.md AC 实现，无附加功能 |
| 2 | 第零章 #2 | 🔒 反范围蔓延 | ✅ | 已明确不重构 X 模块 |
| 3 | 第零章 #3 | 🔒 项目既有方案优先 | ✅ | 复用现有 JsonData + EasyExcel |
| 4 | 第一章 #1 | 🔒 分层结构 | ✅ | 走 controller → service → mapper |
| 5 | 第一章 #3 | 🔒 controller 禁 @Transactional | ✅ | service 层加 @Transactional |
| 6 | 第二章 #1 | 🔒 JsonData 包装 | ✅ | export endpoint 返回 JsonData<String> |
| 7 | 第二章 #5 | 🔒 全局异常 | N/A | 不引入新异常类型 |
| 8 | 第三章 #3 | 🔒 MapperScan 包 | N/A | 不新增 mapper 包 |
| 9 | 第三章 #4 | 🔒 ddl-auto: none | ✅ | 不动 ddl-auto |
| 10 | 第三章 #5 | 🔒 schema 走 db-ops | ✅ | 加索引 SQL 走 db-ops 生成 |
| 11 | 第四章 #2 | 🔒 新 feature 必须有单测 | ✅ | XxxExportServiceImplTest 覆盖核心路径 |
| 12 | 第四章 #5 | 🔒 外部集成 mock | N/A | 不调外部服务 |
| 13 | 第五章 #1 | 🔒 鉴权 | ✅ | endpoint 走 LoginInterceptor |
| 14 | 第五章 #2 | 🔒 @RateLimit | N/A | 内部接口，非 external |
| 15 | 第五章 #4 | 🔒 敏感字段屏蔽 | N/A | 不涉及敏感字段 |
| 16 | 第五章 #5 | 🔒 公开路径白名单 | N/A | 非公开接口 |
| 17 | 第七章 #1 | 🔒 gitnexus_impact | ✅ | 已跑（见上方 Symbol 影响分析表） |
| 18 | 第七章 #3 | 🔒 提交前 detect_changes | ✅ | 每次 commit 前会跑 |
| 19 | 第七章 #5 | 🔒 DDL 走 db-ops | ✅ | 同 #10 |
| 20 | 第七章 #6 | 🔒 PR 走 /ship | ✅ | Phase 7 后用 /ship |
| 21 | 第九章 #5 | 🔒 新 secret 禁明文 | N/A | 不引入 secret |
| ... | ... | ... | ... | ... |

**豁免申请**（如有）：
- 第 X 章 第 Y 条：本期豁免，原因 ...，跟踪 issue ...，最迟修复期限 ...

## 数据流

```
<文字版数据流>
用户点击 [导出] →
  前端 src/views/xxx/index.vue 调用 reqExportXxx() →
  请求 POST /api/xxx/export →
  XxxController.export() →
  XxxService.export() →
  XxxMapper.selectByCondition() →
  EasyExcel 流式写入 →
  返回 application/octet-stream
```

## API 契约（如涉及）

### POST /api/xxx/export

- **请求**：
  ```json
  { "startDate": "2026-01-01", "endDate": "2026-01-31", "filters": {...} }
  ```
- **响应（成功）**：`application/octet-stream`，文件名通过 Content-Disposition
- **响应（失败）**：`{ "code": 500, "message": "..." }`
- **权限**：需要 token，需要 `xxx:export` 权限

## 数据库变更（如涉及）

```sql
-- 添加索引（执行走 db-ops skill）
ALTER TABLE xxx ADD INDEX idx_xxx_created_at (created_at);
```

迁移脚本位置：`<TBD>`
回滚脚本：`<TBD>`

## 边界与异常

- 空数据：返回空 Excel（含表头）
- 超大数据（>10万行）：分批，每批 5000
- 权限不足：401 / 403
- 并发：用 Redis lock 防止同用户重复触发

## 测试策略

| 层 | 内容 | 覆盖 |
|---|---|---|
| 单元测试 | `XxxServiceImplTest.testExport` | 正常 / 空 / 大数据 |
| 集成测试 | `XxxControllerTest.testExportEndpoint` | HTTP 层 + 权限 |
| 手工 QA（fullstack） | 前端点击导出，下载 Excel | 1 个正常场景 + 1 个异常 |

## 风险与回滚

- **风险 1**：大数据导出 OOM → 用流式 EasyExcel，不一次性加载
- **风险 2**：新索引影响写入 → 测试库先验证，生产分批上
- **回滚**：代码 revert + 删除新增索引

## 预计任务数

约 <N> 个 task。详细拆解见 Phase 3 的 tasks.md。
