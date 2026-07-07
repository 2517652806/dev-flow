# Fullstack Mode — 通用

> 跨前后端开发协调上下文。**不绑定具体项目**。
> 进入前先读 `backend.md` 和 `frontend.md`，本文只补**跨端协调**要点。

## 触发条件

需求同时涉及前后端，例如：
- 新接口 + 前端表单
- 改业务规则 + 前端展示新字段
- 跨端的导出 / 上传 / 推送

## 工作目录策略

- 单仓 monorepo：在仓库根操作，命令显式指明目标目录
- 双仓（前后端分仓）：用 `subagent-driven-development` 或显式 cd 处理
- 命令尽量用绝对路径，避免 cwd 混乱导致跑错命令

## Phase 0 — 必须有两份宪章

fullstack mode 启动时检查：
- `.claude/specs/constitution-backend.md`
- `.claude/specs/constitution-frontend.md`

任一缺失 → Phase 0 先把缺的那份做了（用户审阅过）才能进 Phase 1。

## Phase 1 — 写一份 spec

需求是统一的，spec.md 只一份。spec 里不分前后端，只描述**业务需求和用户故事**。

## Phase 2 — plan.md 必须含跨端契约

跨端 feature 的 plan.md 必须明确**前后端契约**章节：

```markdown
## API 契约

### POST /api/<module>/<action>
**请求**：
- query: { ... }
- body: { ... }

**响应（成功）**：<JSON / 二进制 / SSE>
**响应（失败）**：<错误码格式，引用后端宪章第二章>

**前端调用位置**：<src/api/<module>/index.ts 的函数名>
**前端类型位置**：<src/api/<module>/type.ts 的 interface 名>
**后端实现位置**：<controller 文件 + 方法名>
**后端 service**：<service 接口 + impl 类名>
```

字段命名按各自宪章（通常后端 camelCase，前端跟随）。

**plan.md 必须同时包含两份宪章合规章节**：

```markdown
## 宪章合规（backend）
| 条款 | 状态 | 满足方式 |
| ... |

## 宪章合规（frontend）
| 条款 | 状态 | 满足方式 |
| ... |
```

## Phase 3 — tasks.md 拆分原则

典型拆分（串行）：
1. **后端 schema + entity / dto**（如有 DB 变更）
2. **后端 service + 单测**
3. **后端 controller + 集成测试**
4. **前端 API 调用层 + 类型**
5. **前端组件 + 路由**
6. **联调 + 手工 QA**

并行拆分（用 `subagent-driven-development`）：
- 前提：plan.md 的 API 契约已经死板
- subagent A 实现后端（用单测验证契约）
- subagent B 实现前端（用契约 mock 数据 / MSW 验证）
- 主线程合并 + 联调

## Phase 4 联调流程

- 起后端：项目对应的 dev / run 命令
- 起前端：项目对应的 dev:local / dev:<env> 命令
- 用 `/browse` 或 `/qa` skill 打开前端 URL 验证
- 关键检查：
  - 字段名前后端一致
  - 错误码处理（按两份宪章对照）
  - token / 鉴权流程
  - CORS / proxy 配置

## Phase 5 测试

两边都跑：
- 后端：constitution-backend 章节"测试"指定的命令
- 前端：lint + typecheck + build + 手工 QA

## Phase 7 verify

双重合规复核：
- 用 `constitution-backend.md` 复核后端代码
- 用 `constitution-frontend.md` 复核前端代码
- verify.md 两份合规表都要有

## 常见跨端坑

| 坑 | 防范 |
|---|---|
| 字段大小写 / 下划线不一致 | plan.md 契约写死 + 后端宪章字段命名条款 |
| 401 / 403 / 500 处理被前端业务层吃掉 | 拦截器统一处理（前端宪章第二章） |
| 文件下载响应类型不匹配 | blob 响应明确写进契约 |
| CORS / proxy 漏配 | dev 启动时检查 |
| token 不带 / 带错 | 前端拦截器统一加，宪章禁止业务层手写 |
| 错误码格式不统一 | 后端宪章第二章约束 + 前端宪章第二章对应 |
| 时间戳格式（ISO / Unix / 字符串） | 契约里写死 |
| 分页参数命名 | 契约里写死（page/size vs offset/limit vs cursor） |
