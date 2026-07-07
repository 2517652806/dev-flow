# Frontend Constitution — <项目名>

> 前端项目宪章 — **rules 部分**（精简，用于高频合规检查）
> 配套的扫描证据见 `.claude/specs/constitution-frontend.evidence.md`
> 修订需独立 commit。rules 改动升 minor/major；evidence 刷新升 patch。
>
> 每条规则用 `[E*.*]` 引用 evidence 中的扫描证据（例如 `[E1.1]`）。

## 标记说明

每条规则前必须标记等级：

- 🔒 **不可协商**（Non-negotiable）：违反等于流水线 RED ALERT，闸门 ② 红字提示，必须改方案或修订宪章；不接受会话临时豁免
- 📋 **约定**（Convention）：违反等于 yellow warning，闸门 ② 警告提示，可在 spec.md 申请单次豁免

判断标准：**风险高（安全/数据丢失/用户体验断裂）→ 🔒；风格/命名/组织 → 📋**。

---

## 第零章 — 简单性原则 (Simplicity First) 🔒

> 任何项目都适用的核心原则。不需要从代码逆向工程，直接生效。

1. 🔒 **YAGNI**：只实现 spec.md 明确要求的功能。任何"顺便做一下"、"以后可能用得到"的组件 / 工具函数不进 PR
2. 🔒 **反范围蔓延**：Phase 4 期间发现的"顺手优化" → 暂停、开新 feature
3. 🔒 **项目既有方案优先**：能用项目现有 UI 库组件 / 工具函数就不写自己的；能用既有 store / hook 就不新建
4. 📋 **反过度抽象**：≤3 处重复就不要急着抽组件 / composable；先让重复存在，第 4 处再抽

## 元信息

- **项目**：<repo / 模块名>
- **检测到的技术栈**：<例如 Vue 3 + TS strict + Vite 5 + Element Plus + Pinia>
- **建立日期**：YYYY-MM-DD
- **最近修订**：YYYY-MM-DD
- **版本**：1.0.0

## 第一章 — 框架使用范式

> 建议标记：状态管理 / UI 库选型 → 🔒（影响整体架构）；写法风格 → 📋

1. 📋 **组件写法**：<Composition API + script setup / Options API / 函数组件 / class>
   > 证据：<grep `<script setup>` 命中比例>
2. 🔒 **路由模式**：<hash / history / 文件路由>
3. 🔒 **状态管理库与组织**：<Pinia 按模块 / Vuex modules / Redux slices / Zustand stores>
4. 🔒 **UI 组件库**：<Element Plus / Ant Design / MUI / shadcn / 自研>
5. 📋 **主题与样式覆盖**：<是否允许直接改库内部 class>

## 第二章 — API 调用契约

> 建议标记：统一实例 / 拦截器职责 → 🔒（违反会导致 token、错误处理双轨）；组织 / 命名 → 📋

1. 🔒 **HTTP 客户端**：<axios 实例位置 / fetch 包装 / RTK Query>
   > 证据：<src/utils/request.ts 之类>
2. 🔒 **API 调用必须经统一实例**（禁止散落的裸 axios / fetch）
3. 📋 **API 文件组织**：<src/api/<module>/index.ts 模式 / 单一 services.ts / RTK Query API slice>
4. 📋 **TS 类型放置**：<同目录 type.ts / *.types.ts / 内联 interface>
5. 🔒 **请求拦截器职责**：<token / clientType / 错误处理 / loading>
6. 🔒 **响应拦截器职责**：<401 / 403 / 500 处理位置>

## 第三章 — TypeScript

> 建议标记：strict 模式 / any 使用 → 🔒（类型安全是 TS 价值所在）；其他 📋

1. 🔒 **strict 模式**：<是否启用 + 哪些 strict 选项关掉了>
   > 证据：<tsconfig.json>
2. 🔒 **`any` 使用**：<禁用 / 允许但需注释原因>
3. 📋 **类型导入**：<`import type` 强制 / 不强制>
4. 📋 **enum 使用**：<允许 / 偏好 const objects + as const>

## 第四章 — 路由与权限

> 建议标记：路由守卫 / 公开白名单 → 🔒（安全相关）；其他 📋

1. 📋 **路由配置位置**：<routes.ts / 自动生成 / 装饰器>
2. 🔒 **路由守卫位置**：<permission.ts / middleware / layout 中>
3. 🔒 **公开路由白名单**：<login / 404 / 注册 / share 链接>
4. 📋 **菜单与路由的关系**：<同源 / 后端推下来 / 手动同步>

## 第五章 — 组件与目录

> 建议标记：基本都是 📋

1. 📋 **components/ vs views/ 边界**：<views=页面级 / components=可复用>
2. 📋 **组件命名**：<PascalCase 文件 / kebab-case 文件>
3. 📋 **全局组件注册**：<自动 / 手动 main.ts>
4. 📋 **layout 结构**：<header / sider / tabbar / main 的组织>

## 第六章 — 样式

> 建议标记：样式方案选型 → 🔒（全局影响）；其他 📋

1. 🔒 **样式方案**：<SCSS / CSS Modules / Tailwind / styled-components>
2. 📋 **全局变量位置**：<src/styles/variable.scss / tailwind.config.js / theme tokens>
3. 📋 **变量命名约定**：<$base- 前缀 / --color- 前缀>
4. 📋 **scoped 样式优先级**：<scoped / module / 全局>
5. 📋 **UI 库主题覆盖方式**：<官方变量 / 自研 SCSS 覆盖>

## 第七章 — 表单 / 国际化 / 校验

> 建议标记：基本都是 📋

1. 📋 **表单库**：<Element Plus form / antd form / react-hook-form / VeeValidate>
2. 📋 **校验规则**：<同步 / 异步 / 自定义 validator 位置>
3. 📋 **国际化**：<vue-i18n / react-intl / i18next / 不支持 i18n>
4. 📋 **文案位置**：<语言包文件 / 内嵌字符串>

## 第八章 — 测试

> 建议标记：覆盖底线 / 自动化 QA / 条件 TDD → 🔒；命名 / 流程 → 📋

1. 📋 **测试框架**：<vitest / jest / cypress / playwright / 无测试>
   > 证据：<package.json devDependencies>

2. 🔒 **测试覆盖底线**：
   - 若项目装了测试框架（vitest / jest / playwright 任一）：工具函数必须测；关键组件至少 1 个测试覆盖核心交互
   - 若项目无测试框架：覆盖底线由 `/qa` skill 的场景测试承担（见下方第 4 条）

3. 🔒 **条件 TDD**：
   - **若项目装了测试框架**：遵循后端宪章同款 TDD 流程（test commit 先于 impl commit，第一版必须失败过；commit message 用 `test(<NNN>):` / `feat(<NNN>):` 区分）
   - **若项目无测试框架**：不强制 TDD，由 `/qa` + `/design-review` skill 兜底做 test-after-code 自动化场景测试
   - 项目何时升级"装测试框架 + 启用 TDD"：当首次有"复杂业务逻辑（多状态机 / 计算 / 校验）的纯 TS 函数"出现时

4. 🔒 **自动化 QA**（UI 改动）：必须跑 `dev-flow-implement` skill 的 Step F1~F6
   - `/qa` skill 做业务场景测试（golden / 错误 / 边界）
   - `/design-review` skill 做视觉 audit
   - 鉴权页用 `/setup-browser-cookies`
   - 性能敏感页用 `/benchmark`
   - 证据落 `.claude/specs/<NNN>/qa-evidence/`

5. 📋 **E2E 流程**：<是否有 / 何时跑>

## 第九章 — 构建与环境

> 建议标记：环境配置位置 / API 地址来源 → 🔒（错了就连错环境）；其他 📋

1. 📋 **环境命名**：<dev / dev:local / dev:test / build:test / build:pro>
2. 🔒 **环境配置位置**：<.env.<mode> / vite.config 内 mode 分支>
3. 🔒 **后端 API 地址来源**：<.env / proxy / 运行时注入>
4. 📋 **构建产物结构**：<dist 目录布局、是否分 chunk>
5. 📋 **静态资源 CDN / 公共前缀**：<约定>

## 第十章 — 性能与体验

> 建议标记：基本 📋（除非有 SLA / Web Vitals 合规要求）

1. 📋 **首屏加载基线**：<LCP < ?s>
2. 📋 **路由懒加载**：<是否强制 / 哪些豁免>
3. 📋 **图片处理**：<懒加载 / 响应式 / 格式（webp / avif）>
4. 🔒 **错误边界**：<全局错误捕获位置 / 用户提示策略>
5. 📋 **loading 状态**：<全局 loading / 局部 skeleton / 进度条>

## 第十一章 — 安全

> 建议标记：**全章基本都是 🔒**（XSS / token 泄露后果严重）

1. 🔒 **token 存储**：<localStorage / sessionStorage / cookie httpOnly>
2. 🔒 **XSS 防护**：<v-html / dangerouslySetInnerHTML 使用规则>
3. 🔒 **敏感操作**：<二次确认 / 验证码 / SMS>
4. 📋 **CSP / CORS**：<是否配置>

## 第十二章 — Dev-flow 流程强制

> 注意：在没有启用 `hooks/gate-enforcement.example.sh` 时，下列规则是 advisory。要硬强制必须配 hook。

1. 📋 **任何 feature 走 dev-flow 完整流水线**（小改可在 spec.md 豁免）
2. 📋 **闸门 ⓪ / ① / ② / ③ 经过用户明确确认**
3. 🔒 **每过一个闸门必须写 `.state/gate-N-approved` 文件**——不要伪造
4. 📋 **Phase 5 测试必须**：跑 lint + build + (UI 改动)手工 QA
5. 📋 **Phase 7 verify 不可跳过**
6. 📋 **宪章修订规则**：独立 commit，version 按 major/minor/patch

## 例外条款

> Phase 0 逆向工程发现的不一致项 / 用户批准的豁免。
> 🔒 规则的豁免必须有"跟踪 issue"且记录最迟修复期限；📋 规则的豁免可仅记原因。

- <例：legacy Vuex 模块暂不迁 Pinia（违反 🔒 第一章 第 3 条），跟踪 #45，下个季度迁>
- <例：3 个旧页面用 Options API，本期保留（违反 📋 第一章 第 1 条），技术债>

---

## 治理 (Governance)

### 优先级（冲突时按此顺序判定）

```
1. 本宪章 🔒 条款       ← 最高，不接受会话级覆盖
2. 本宪章 📋 条款       ← 高，可在 spec.md 申请单次豁免
3. CLAUDE.md            ← 操作信息，与宪章冲突时宪章赢
4. 当前会话指令          ← 与宪章冲突的会话指令应被拒绝并解释
5. AI 默认行为 / 训练偏好  ← 最低
```

### 违反处置

- 🔒 违反 → 流水线 RED ALERT，**必须**：改方案 / 修订宪章 / 写例外条款 + 跟踪 issue
- 📋 违反 → yellow warning，可在 spec.md 申请单次豁免；连续 ≥ 3 次同条违反 → 提示修订宪章

### 修订宪章

- **必须独立 commit**：`chore: amend frontend constitution v<old> → v<new> — <原因>`
- 不允许混在 feature commit 里
- 版本号：**major**=删条款 / 颠覆性改 / 改 🔒↔📋；**minor**=新增条款；**patch**=措辞 / 补证据

### 宪章在会话中的可见性

宪章必须在每次 Claude 会话启动时可见。Phase 0 完成后自动建议：

1. **在 CLAUDE.md 顶部加 `@` 导入**：
   ```
   @.claude/specs/constitution-frontend.md
   ```
2. **加 AI 触发器段**（见 Phase 0 Step 6 的建议模板）

## 修订记录

| 日期 | 版本 | 改动 | 原因 |
|---|---|---|---|
| YYYY-MM-DD | 1.0.0 | 建立 | 代码逆向工程 + 用户审阅 |
