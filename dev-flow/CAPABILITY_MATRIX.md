# dev-flow 能力矩阵

> 当前 dev-flow 工作流的能力构成 + 第三方依赖 + 降级策略。

## 自有 skill（8 个）

| Skill | 角色 |
|---|---|
| `/dev-flow` | Umbrella，一次跑完 Phase 0~7 |
| `/dev-flow-constitution` | Phase 0 宪章逆向工程 |
| `/dev-flow-specify` | Phase 1 需求分析 |
| `/dev-flow-plan` | Phase 2 技术方案 + 影响面 4 层 |
| `/dev-flow-tasks` | Phase 3 任务拆解 |
| `/dev-flow-implement` | Phase 4-6 实现 + 测试 + 修复 |
| `/dev-flow-verify` | Phase 7 验收 |
| `/dev-flow-status` | 辅助：进度 / 切换 / 列表 |

加 1 个共享资源目录（templates / modes / hooks / README.md / CAPABILITY_MATRIX.md），1 个 plan 文件（`C:\Users\ZY\.claude\plans\effervescent-watching-spindle.md`）。

## Phase × 第三方能力矩阵

|  | superpowers (方法论) | gstack (执行) | MCP / 项目工具 | Claude Code 原生 |
|---|---|---|---|---|
| **Phase 0 constitution** | — | — | GitNexus（如项目有）+ Glob/Grep | Read/Write/Glob/Grep |
| **Phase 1 specify** | **brainstorming** | — | — | Skill 调用 |
| **Phase 2 plan** | **writing-plans**；可选 plan-eng-review / codex | — | GitNexus impact；db-ops 写 DDL | Read/Write |
| **Phase 3 tasks** | — | — | — | Write |
| **Phase 4-6 implement** | **TDD**, **subagent-driven** / **executing-plans**, **systematic-debugging** | **qa**, **design-review**, **setup-browser-cookies**, browse, benchmark | GitNexus detect_changes / rename；db-ops 执行 DDL | Bash 跑测试 / TodoWrite |
| **Phase 7 verify** | **verification-before-completion** | qa (可选最终验) | GitNexus detect_changes | Read |
| **Phase 7 后**（出 PR / 部署） | — | **/ship**；可选 /land-and-deploy, /canary | — | — |

加粗 = **必需依赖**（缺则功能严重退化）；其他 = 可选。

## 依赖关系图

```
                      ┌────────────────┐
                      │   /dev-flow    │  (umbrella, Skill 调度)
                      └────────┬───────┘
                               │
        ┌──────────┬───────────┼───────────┬────────────┬─────────────┐
        │          │           │           │            │             │
        ↓          ↓           ↓           ↓            ↓             ↓
   constitution  specify     plan        tasks      implement       verify
        │          │           │                        │              │
        │          │           │                        │              │
        │      brainstorming  writing-plans            │         verification-
        │       (superpowers)  (superpowers)           │       before-completion
        │                       │                       │         (superpowers)
        │                       │                       │
        │                       │                       ├──── test-driven-development (sp)
        │                       │                       ├──── subagent-driven OR executing-plans (sp)
        │                       │                       ├──── systematic-debugging (sp)
        │                       │                       ├──── qa (gstack) — 业务场景自动化
        │                       │                       ├──── design-review (gstack) — 视觉
        │                       │                       ├──── setup-browser-cookies (gstack)
        │                       │                       ├──── benchmark (gstack) — Lighthouse
        │                       │                       └──── browse (gstack) — 底层 primitive
        │                       │
        │                       └──── 可选：plan-eng-review (gstack) / codex (gstack)
        │
        └────── (Glob/Grep + 项目 CLAUDE.md，无外部 skill)

  贯穿全程：
    ┌── GitNexus MCP (gitnexus_impact / detect_changes / query / context / rename)
    ├── /db-ops (DDL 执行)
    └── PreToolUse hook (gate-enforcement.sh) — 闸门 + TDD 硬拦截

  Phase 7 后：
    └── /ship → /land-and-deploy → /canary  (gstack 链式)

sp = superpowers, gstack 不缩写
```

## 第三方依赖清单 + 用途 + 缺失降级

### superpowers 系列（方法论层）

| Skill | 谁用 | 干什么 | 缺失时降级 |
|---|---|---|---|
| `brainstorming` | specify | 探索意图 / 用户故事 / 边界 | Claude 直接结构化提问，少了多轮精炼 |
| `writing-plans` | plan | 输出技术方案 | Claude 直接按 `templates/plan.md` 填，少了 plan 精炼步骤 |
| `test-driven-development` | implement | TDD 红绿重构节奏 | implement SKILL.md 内的红绿步骤兜底（仍能跑） |
| `subagent-driven-development` | implement (有并行任务时) | 并行 task 调度 | 退化为串行 (`executing-plans` 或直接顺序跑) |
| `executing-plans` | implement (强串行时) | 单线程跑 task 列表 | implement SKILL.md 内步骤兜底 |
| `systematic-debugging` | implement debug 循环 | 测试失败时找根因 | 用 gstack 的 `/investigate` 替代；或裸 Claude debug（不推荐） |
| `verification-before-completion` | verify | 验前先收集证据 | verify SKILL.md 内的"用实际代码验证"兜底 |

### gstack 系列（执行层）

| Skill | 谁用 | 干什么 | 缺失时降级 |
|---|---|---|---|
| `/browse` | qa 底层 | 浏览器自动化 primitive | 没法做前端 UI 自动化测试 |
| `/qa` | implement Step F3 | 业务场景测试 + **自动修 bug 循环** | **大幅退化**——纯手工 QA，覆盖率不可控 |
| `/qa-only` | （备用） | 只出报告版本 | 同上 |
| `/design-review` | implement Step F4 | 视觉一致性 audit + 自动修 | 退化为肉眼比对，视觉问题易漏 |
| `/setup-browser-cookies` | implement Step F1 | 鉴权页 cookie 导入 | 鉴权页自动化 QA 卡在登录页 |
| `/benchmark` | implement Step F5 | Lighthouse / Web Vitals 基线 | 性能无量化数据 |
| `/ship` | Phase 7 后 | 创建 PR 标准流程 | 退化为裸 `gh pr create`，少 CHANGELOG / VERSION 等 |
| `/land-and-deploy` | ship 后 | 部署 + 健康检查 | 用 CI 默认流程 |
| `/canary` | 部署后 | 灰度监控 | 用项目自己的监控 |
| `/codex` | plan 可选 | 对抗评审 | 缺一个独立视角 |
| `/plan-eng-review` | plan 可选 | 工程评审 | 缺一个独立视角 |
| `/investigate` | （备用 debug） | 替代 systematic-debugging | 用 superpowers debug 或裸 debug |

### MCP / 项目工具

| 工具 | 谁用 | 干什么 | 缺失时降级 |
|---|---|---|---|
| GitNexus MCP | plan / implement / verify | Symbol 影响分析 / 变更检测 / 安全 rename | 退化为 grep + IDE 手工分析，准确度下降，影响面 4 层只剩 grep 能做的部分 |
| `/db-ops` | plan 写 SQL / implement 执行 | DDL 安全执行 + 测试库直跑 + 生产 SQL 模板 | 裸 `mysql -e`，风险大；不应做生产改 |

### Claude Code 原生

| 能力 | 用途 |
|---|---|
| Skill 工具 | umbrella 调度 + phase 间 Skill 调用 |
| Bash | 跑测试 / git / npm / mvn |
| Read / Write / Edit | 文件操作 |
| Glob / Grep | 影响面分析 / 宪章证据收集 / 跨端调用方查找 |
| TaskCreate / TaskUpdate（或 TodoWrite） | 任务跟踪（按环境支持选） |
| PreToolUse hook (`gate-enforcement.example.sh`) | **闸门 + TDD 硬强制**（启用后 git commit 时拦截违规） |

## 在项目中自查当前能力配置

跑 `/dev-flow-status` 看：

- 已有的宪章（backend / frontend / 两份）+ 各自 `last-scan` 距今天数
- 当前 in-progress feature 列表 + 闸门状态
- CURRENT 指针

跑 `ls .claude/hooks/gate-enforcement.sh` 看 hook 是否启用。

跑 `git grep -l jacoco pom.xml` / `git grep -l vitest package.json` 看测试 / 覆盖率工具是否就位。

具体项目的能力快照建议落在该项目的 `.claude/dev-flow-status.md`（手维护或 `/dev-flow-status` 输出），不要混进本仓库的通用矩阵。

## 自有 vs 第三方 占比估算

按"功能实现归谁负责"粗算：

| 层 | 自有占比 | 第三方占比 |
|---|---|---|
| 流程编排 / 闸门 / 状态管理 | **100%** 自有 | 0 |
| 宪章逆向工程 + rules/evidence 体系 | **100%** 自有 | 0 |
| 影响面 4 层（Symbol/测试/数据/跨端） | **70%** 自有（grep + 宪章对比） | 30%（GitNexus + db-ops） |
| 实际跑测试 | **5%** 自有（编排） | **95%** 第三方（mvn/npm 工具链 + gstack /qa） |
| TDD 节奏 | 50% 自有（实施步骤 + hook 校验） | 50% 第三方（superpowers:TDD 方法论） |
| 自动化 QA / 视觉 / 性能 | 0% 自有 | **100%** gstack |
| 失败根因分析 | 10% 自有 | 90% superpowers / gstack |

**结论**：dev-flow 本质上是**编排器 + 闸门系统 + 宪章治理**，把 superpowers（方法论）+ gstack（执行）+ 项目工具（GitNexus / db-ops）粘合成一条流水线。自有代码不重复实现"跑测试"、"开浏览器"、"调用 Lighthouse"这些 — 全部委托给第三方。

## 何时考虑移除 / 替换某个依赖

- **superpowers 系列**：实质上是 prompt-engineering 文档，不调用即不执行；想换成自己的方法论文档随时可以（改 phase SKILL.md 里的 `Skill(skill="superpowers:xxx")` 调用即可）
- **gstack `/qa`** ：这是流水线最重的外部依赖；若要替换，需要装项目内置 E2E（playwright / cypress）+ 改 implement Step F3 走项目命令
- **gstack `/ship`**：替换成自定义 PR 创建脚本即可
- **GitNexus**：项目层选择；不用就退化为 grep
- **Hook**：纯可选；不启用流水线照样跑，只是 enforcement 退化为 advisory

## 更新本文档的时机

- 新增 / 删除 phase skill
- 改了某 phase 调用的第三方 skill
- 加 / 撤掉某个 MCP 或工具
- 升级 hook 加新检查
