# Frontend Mode — 通用

> 通用前端开发上下文。**不绑定具体项目**。项目专属信息从下列源拿：
> - `<repo>/CLAUDE.md`
> - `.claude/specs/constitution-frontend.md`
> - `package.json` / `tsconfig.json` / `vite.config.*` / `next.config.*`

## 启动时要做的

1. **嗅探技术栈**（参考 `phases/00-constitution.md` 的 Step 1）
2. **读 CLAUDE.md**（如存在）
3. **读 `.claude/specs/constitution-frontend.md`**（如存在）
4. 若 constitution 不存在 → 走 Phase 0

## 主流前端栈速查

### Vue 3

| 信号 | 通常的实践 |
|---|---|
| `package.json` 含 `vue@3` | |
| `<script setup lang="ts">` | Composition API + script setup 是主流 |
| `vite.config.*` | Vite 构建 |
| `pinia` / `vuex@4` | 状态管理 |
| `vue-router@4` | 路由 |
| Element Plus / Naive UI / Vant | UI 库 |
| 测试：vitest / jest + @vue/test-utils | |

### Vue 2

| 信号 | 通常的实践 |
|---|---|
| `package.json` 含 `vue@2` | Options API 为主，Composition API 需 plugin |
| `vue-cli` / `vite` 二选一 | |
| Vuex 3 | |

### React + Vite

| 信号 | 通常的实践 |
|---|---|
| `react` + `vite` | 函数组件 + hooks |
| `react-router-dom` | 路由 |
| Redux Toolkit / Zustand / Jotai | 状态管理 |
| MUI / Ant Design / Chakra / shadcn | UI 库 |
| 测试：vitest / jest + @testing-library/react | |

### Next.js

| 信号 | 通常的实践 |
|---|---|
| `next` | App Router (Next 13+) / Pages Router |
| 文件路由 | `app/` 或 `pages/` |
| Server Components / Server Actions（App Router） | |
| 测试：jest + playwright | |

### Nuxt

| 信号 | 通常的实践 |
|---|---|
| `nuxt` | 类似 Next 的文件路由 |
| `pages/` / `composables/` / `server/` | 约定目录 |

### Angular

| 信号 | 通常的实践 |
|---|---|
| `@angular/core` | 强约定：模块 / 组件 / 服务 |
| `*.module.ts` / `*.component.ts` / `*.service.ts` | |
| RxJS | 异步主流 |
| 测试：jasmine + karma 或 jest | |

### Svelte / SvelteKit

| 信号 | 通常的实践 |
|---|---|
| `svelte` / `@sveltejs/kit` | 单文件组件 `.svelte` |
| `+page.svelte` / `+layout.svelte` | SvelteKit 文件路由 |
| 内置 stores | 状态管理 |

### Solid

| 信号 | 通常的实践 |
|---|---|
| `solid-js` | 类 React 语法但响应式更细粒度 |

## 通用前端开发模式

| 模式 | 内容 |
|---|---|
| API 调用集中化 | 必须有统一的 HTTP 客户端实例，禁止散落的裸 axios/fetch |
| 类型与 API 同地 | TS 类型放在 API 调用的同目录或同文件 |
| 路由守卫集中 | 权限校验在一个文件，不在组件里散落判断 |
| 全局状态克制 | 能用 prop / composable / 组件局部 state 就不用全局 store |
| 错误边界 | 全局错误处理 + 用户友好提示 |
| Loading 状态 | 统一策略（全局 / 局部 skeleton） |
| 样式隔离 | scoped CSS / CSS Modules / Tailwind utility |
| 环境配置 | `.env.<mode>` 或 vite/next config 内分支 |
| 代码分割 | 路由级懒加载 |

## 启动时必读

每次进 frontend mode：

1. **读 CLAUDE.md**：拿到具体命令、关键目录、构建命令
2. **读 `.claude/specs/constitution-frontend.md`**：拿到约束
3. **读 `package.json` 的 scripts**：知道有哪些可跑命令
4. **检查 `tsconfig.json`**：判断 TS 严格度

## Phase 4 implement 在 frontend mode 的额外要求

- API 调用必须经统一实例（按 constitution 第二章）
- 新页面：必须注册路由 + 配套类型 + 验证权限
- 涉及表单：用项目统一的表单库 + 校验规则
- 涉及样式：用项目统一的变量 / token，禁止内联硬编码颜色

## Phase 5 测试命令推断

| 用途 | 默认命令 |
|---|---|
| Lint | `npm run lint` |
| 类型检查 | `npm run typecheck` / `tsc --noEmit` |
| 单测 | `npm test` / `npm run test` |
| E2E | `npm run e2e` / `npx playwright test` / `npx cypress run` |
| 构建（测试环境） | `npm run build:test` / `npm run build` |
| Dev server | `npm run dev` |

具体命令以 `package.json` scripts 为准。

## UI 改动的手工 QA

- 起 dev server（项目对应 dev 命令）
- 用 `/browse` 或 `/qa` skill 跑场景 + 截图
- 至少覆盖：golden path + 1 个错误场景 + 1 个边界

## 测试报告归档路径（dev-flow-implement / verify 用）

| 工具 | 报告源 |
|---|---|
| Vitest | `coverage/` + `coverage/lcov-report/` |
| Jest | `coverage/` + `coverage/lcov-report/` |
| Playwright | `playwright-report/` + `test-results/` |
| Cypress | `cypress/screenshots/` + `cypress/videos/` + `cypress/reports/` |

**归档目标位置**：
- `.claude/specs/<NNN>/test-reports/frontend/coverage/`
- `.claude/specs/<NNN>/test-reports/frontend/e2e/`（playwright / cypress）
- `.claude/specs/<NNN>/test-reports/frontend/summary.md`

## 项目 overrides

```yaml
# 示例 — monorepo 子目录：
# frontend_root: apps/web
# test_source: apps/web/coverage
```

未设置 → 用项目根 + 上表默认。
