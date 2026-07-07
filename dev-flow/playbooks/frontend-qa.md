# Playbook：前端自动化 QA 完整流程

> 被 `dev-flow-implement/SKILL.md` 的"前端 / 全栈 UI 改动"小节引用。
> frontend / fullstack mode 必跑；仅纯后端 feature 可跳过本文件。

**superpowers 只给方法论，不提供运行环境**——以下"自动化测试"实际全靠 gstack skill 系列驱动。

## Step F1 — 前置准备

```bash
# fullstack 必须先起后端 dev
cd <backend-dir>
<项目对应的 dev 启动命令>   # 例：mvn spring-boot:run -Dspring-boot.run.profiles=dev

# 起前端 dev（背景跑，记下 url + port）
cd <frontend-dir>
<项目对应的本地 dev 命令>   # 例：npm run dev:local
# 输出形如：http://localhost:5173 → 记下来给后续 skill 用
```

**鉴权页面**：若 spec.md 涉及的页面在登录态后，必须先：

```
Skill(skill="setup-browser-cookies")
# 跳出 picker UI，从你真实的 Chromium 导入 cookie domain
```

否则 `/qa` 起的 headless 浏览器会卡在登录页。

## Step F2 — 自动化前端测试（项目内置）

| 类型 | 命令 | 何时强制 |
|---|---|---|
| Lint | `npm run lint` | 始终 |
| 类型检查 | `npm run typecheck` 或 `tsc --noEmit` | TS 项目始终 |
| 构建 | `npm run build:test` | 始终（catch SCSS / import 错） |
| 组件单测 | `npm test` / `vitest run` / `jest` | 项目装了就跑 |
| 项目 E2E | `npx playwright test` / `npx cypress run` | 项目装了就跑 |

**注意**：`build:test` 过 ≠ 运行时正常。Element Plus / antd 等 UI 库的 prop 写错可能编译过但运行红——靠 F3/F4 兜底。

## Step F3 — 功能自动化 QA（`/qa` skill）

调用 gstack 的 `/qa` skill 做**业务场景级**自动化测试 + 自动修 bug 循环：

```
Skill(skill="qa", args="<URL> <场景描述>")
```

**`/qa` 自带能力**：
- 起 headless 浏览器（基于 `/browse` primitive）
- 跑场景：点击 / 填表 / 上传 / 处理对话框 / 断言 DOM
- 截图 before / after
- 失败时**直接改源代码**修 bug + 重测 + 再修，循环到通过或卡死
- 出健康分数 + 修复证据 + ship-readiness 摘要

**三档选择**（按 feature 重要程度）：

| 档 | 覆盖 | 何时用 |
|---|---|---|
| Quick | Critical + High 优先级问题 | 小改动、内部工具页 |
| Standard（默认） | 上面 + Medium | 一般 feature |
| Exhaustive | 上面 + Cosmetic | 客户面、关键流程 |

**必跑场景**（来自 spec.md AC）：
- ✅ Golden path：AC#1 的主流程
- ✅ 至少 1 个错误场景（表单校验失败 / API 4xx / 网络超时）
- ✅ 至少 1 个边界（空数据 / 长字符串 / 大列表分页 / 极端日期）

**响应式**：`/qa` 自动测桌面 + 移动 viewport，不需要额外配置。

## Step F4 — 视觉自动化 QA（`/design-review` skill）

```
Skill(skill="design-review", args="<URL of the changed page>")
```

**能 catch 什么**：
- 视觉不一致（间距 / 对齐 / 字号层级混乱）
- AI slop 模式（过多渐变、emoji 滥用、错误的"光标 + 跟随 tooltip"等典型 LLM 生成痕迹）
- 慢交互（按钮点击响应 > 200ms 没 loading）
- 配色 / 对比度问题（无障碍）

**自动修循环**：发现问题 → 改源代码 → 重截图比对 → 直到通过或人工介入。每个修复独立 commit。

> 项目里有 `DESIGN.md` / 设计稿时 `/design-review` 会对照；没有则用通用设计原则。

## Step F5 — 性能基线（可选，按 spec 要求）

若 spec.md 的验收标准含性能指标（"首屏 < 2s"、"LCP < 2.5s"）：

```
Skill(skill="benchmark", args="<URL>")
```

建 Lighthouse / Web Vitals baseline + 与上次对比，回归时报警。

## Step F6 — 证据落地

所有 QA 产物（截图 / 测试报告 / Lighthouse 分数）落到：

```
.claude/specs/<NNN>/qa-evidence/
├── screenshots/
│   ├── before-T001.png
│   ├── after-T001.png
│   └── ...
├── qa-report.md          # /qa 输出的健康分 + 修复清单
├── design-review.md      # /design-review 输出
└── lighthouse.json       # /benchmark 输出（如有）
```

verify.md 引用这些证据（路径相对 spec 目录）。

## 失败处理

| `/qa` 或 `/design-review` 自动修不掉的情况 | 做法 |
|---|---|
| 业务逻辑错（不是表面 bug） | `superpowers:systematic-debugging` 找根因，可能要回 `/dev-flow-plan` 改方案 |
| 视觉问题但没设计稿可对照 | 暂停问用户："这个间距 / 颜色你想要 X 还是 Y？" |
| 同一场景 ≥ 3 次循环仍失败 | 暂停问用户，列试过的假设 |
| 跨浏览器差异（Chromium pass、Firefox fail） | 写进 verify.md 的"已知限制"或扩 spec.md 加 Firefox 支持需求 |

## skill 协作总表

| 任务 | 用什么 | 主线 / 辅 |
|---|---|---|
| 写前端单测 | 项目自带的 vitest/jest + `superpowers:test-driven-development` | 主 / 方法 |
| 跑后端测试 | Bash `mvn test` 等 | 主 |
| 跑前端单测 | Bash `npm test` 等 | 主 |
| 业务场景 QA | `/qa` | **主** |
| 视觉 audit | `/design-review` | **主** |
| 鉴权登录 | `/setup-browser-cookies` | 前置准备 |
| 性能 | `/benchmark` | 按需 |
| 浏览器底层操作 | `/browse` | 兜底（`/qa` 已封装它，一般不直接用） |
| 测试失败找根因 | `superpowers:systematic-debugging` | 方法 |
| 最终验证完整性 | `superpowers:verification-before-completion`（在 `/dev-flow-verify` 中） | 方法 |
