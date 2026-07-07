# dev-flow 架构图

> 5 张 mermaid 图覆盖完整工作流：分层架构 / 闸门状态机 / 归档与历史记忆 / scripts 与 hook 依赖 / 产物结构。
> mermaid 在 GitHub / VSCode / Obsidian / Cursor / Claude Code 渲染器里都能直接看图。

---

## 图 1：分层架构

dev-flow 由 5 层构成。上层调用下层，绝不反向。

```mermaid
graph TB
    USER([用户输入<br/>/dev-flow 或 /dev-flow-*])

    subgraph L1["🟧 第 1 层：自有 phase skill（9 个）"]
        UMBRELLA[dev-flow<br/>umbrella]
        CONST[dev-flow-constitution<br/>Phase 0]
        SPEC[dev-flow-specify<br/>Phase 1]
        PLAN[dev-flow-plan<br/>Phase 2]
        TASKS[dev-flow-tasks<br/>Phase 3]
        IMPL[dev-flow-implement<br/>Phase 4-6]
        VERIFY[dev-flow-verify<br/>Phase 7]
        STATUS[dev-flow-status<br/>辅助]
        QUICK[dev-flow-quick<br/>⚡ 小改动逃生]
    end

    subgraph L2["🟪 第 2 层：dev-flow 内部组件"]
        COMMIT[scripts/commit.sh<br/>格式单点定义 + TDD 顺序]
        STATE[scripts/state.sh<br/>NNN / 闸门 / 归档 / 反哺]
        PLAYBOOK[playbooks/<br/>tdd-cycle · test-and-fix · frontend-qa]
        HOOK[hooks/gate-enforcement.sh<br/>commit/push 兜底]
    end

    subgraph L3["🟦 第 3 层：superpowers 方法论"]
        BRAIN[brainstorming]
        WP[writing-plans]
        TDD[test-driven-development]
        SDD[subagent-driven]
        EP[executing-plans]
        SDB[systematic-debugging]
        VBC[verification-before-completion]
    end

    subgraph L4["🟩 第 4 层：gstack 执行"]
        QA[/qa/]
        DR[/design-review/]
        BR[/browse/]
        SBC[/setup-browser-cookies/]
        BCH[/benchmark/]
        SHIP[/ship/]
        L2D[/land-and-deploy/]
        CANARY[/canary/]
        CODEX[/codex/]
    end

    subgraph L5["🟨 第 5 层：MCP / 项目工具 / 原生"]
        GN[GitNexus MCP<br/>impact · detect_changes · query]
        DBO[/db-ops/]
        NATIVE[Claude Code 原生<br/>Bash · Read · Write · Edit · AskUserQuestion]
    end

    USER --> UMBRELLA
    USER -.分段.-> CONST & SPEC & PLAN & TASKS & IMPL & VERIFY & STATUS
    USER -.⚡ 小改动.-> QUICK

    UMBRELLA ==> CONST & SPEC & PLAN & TASKS & IMPL & VERIFY

    QUICK --> COMMIT & STATE

    SPEC --> BRAIN
    SPEC --> STATE
    PLAN --> WP
    PLAN -.可选.-> CODEX
    IMPL --> TDD & SDD & EP & SDB
    IMPL --> COMMIT & STATE & PLAYBOOK
    IMPL --> QA & DR & SBC & BCH
    VERIFY --> VBC
    VERIFY --> STATE
    STATUS --> STATE

    HOOK -.source.-> COMMIT & STATE
    HOOK -.拦截.-> NATIVE

    UMBRELLA -.Phase 7 后.-> SHIP --> L2D --> CANARY

    PLAN --> GN
    IMPL --> GN
    VERIFY --> GN
    PLAN --> DBO
    IMPL --> DBO

    classDef self fill:#ffe6cc,stroke:#d79b00,stroke-width:2px,color:#000
    classDef internal fill:#e1d5e7,stroke:#9673a6,stroke-width:2px,color:#000
    classDef sp fill:#dae8fc,stroke:#6c8ebf,color:#000
    classDef gs fill:#d5e8d4,stroke:#82b366,color:#000
    classDef tool fill:#fff2cc,stroke:#d6b656,color:#000

    class UMBRELLA,CONST,SPEC,PLAN,TASKS,IMPL,VERIFY,STATUS,QUICK self
    class COMMIT,STATE,PLAYBOOK,HOOK internal
    class BRAIN,WP,TDD,SDD,EP,SDB,VBC sp
    class QA,DR,BR,SBC,BCH,SHIP,L2D,CANARY,CODEX gs
    class GN,DBO,NATIVE tool
```

**关键变化（与上一版对比）**：
- 新增第 2 层"dev-flow 内部组件"——`scripts/` + `playbooks/` + `hooks/` 都是 dev-flow 自有但可复用的基础设施
- hook 不再独立挂在 L1 边上，而是明确 source 自 commit.sh + state.sh（B2 已修）

---

## 图 2：流水线状态机 + 闸门 + 强制人审

```mermaid
%%{init: {'theme':'base', 'themeVariables': {'primaryColor':'#ffe6cc','primaryTextColor':'#000','primaryBorderColor':'#d79b00','lineColor':'#666','fontSize':'14px'}}}%%
stateDiagram-v2
    [*] --> Phase0: 项目首跑
    [*] --> Phase1: 宪章已存在

    Phase0: Phase 0 宪章
    Phase0 --> gate0: 用户审

    gate0: 闸门 ⓪ advisory
    gate0 --> Phase1: 通过

    Phase1: Phase 1 specify
    Phase1: ↑ search-archive 检索历史
    Phase1 --> gate1: 用户审

    gate1: 闸门 ① advisory
    gate1 --> Phase2: 通过
    gate1 --> [*]: 停

    Phase2: Phase 2 plan
    Phase2 --> gate2: 用户审

    gate2: 闸门 ② advisory<br/>+ 强制人审触发器
    gate2 --> Phase3: 无高风险
    gate2 --> AUQ2: 高风险

    AUQ2: AskUserQuestion 强制人审<br/>🔒违反 OR HIGH/CRITICAL<br/>OR DDL OR 跨端≥3
    AUQ2 --> Phase3: 继续
    AUQ2 --> Phase2: 改方案
    AUQ2 --> [*]: 停

    Phase3: Phase 3 tasks
    Phase3 --> Phase4to6: 无独立闸门

    Phase4to6: Phase 4-6 implement<br/>↑ resolve_nnn + smart resume<br/>↑ TDD 红绿重构 via commit.sh<br/>↑ 测试归档 to test-reports/
    Phase4to6 --> Phase7: 全部 task PASS

    Phase7: Phase 7 verify
    Phase7 --> gate3: 用户审

    gate3: 闸门 ③ advisory<br/>+ 强制人审触发器
    gate3 --> ShipReady: 全绿
    gate3 --> AUQ3: 有 ❌

    AUQ3: AskUserQuestion 强制人审<br/>验收❌ OR 🔒❌ OR 测试失败<br/>OR 意外改动 OR TDD 违规
    AUQ3 --> ShipReady: 豁免 ship
    AUQ3 --> Phase4to6: 返工
    AUQ3 --> [*]: 停

    ShipReady: ship-ready<br/>gate-3-approved
    ShipReady --> Ship: /ship
    Ship --> Land: /land-and-deploy
    Land --> Archive: state.sh archive

    Archive: 归档<br/>移 .archive/<br/>写 INDEX.md + meta.json<br/>反哺 evidence
    Archive --> [*]
```

**关键变化**：
- 闸门 ②③ 不再仅是文字 advisory —— 命中 4-5 个高风险触发条件时**强制 AskUserQuestion**（S2 修复，Auto Mode 钻不过）
- 实现期加了 smart resume 检测分支（S1 修复）
- 终态明确：`ship-ready` → `ship` → `land-and-deploy` → `archive`（不再原地杵着）

---

## 图 3：归档与历史记忆三层机制（新增）

```mermaid
flowchart LR
    subgraph Live["活目录 .claude/specs/<NNN>/"]
        A1[spec.md]
        A2[plan.md]
        A3[tasks.md<br/>含 TDD 证据 + 修复历史]
        A4[verify.md]
        A5[.state/gate-3-approved]
    end

    subgraph CMD["state.sh archive 命令"]
        C1[校验 gate-3]
        C2[抽取 goal / impact / meta]
        C3[mv 到 .archive/]
        C4[写 INDEX.md 行]
        C5[写 shipped-meta.json]
        C6[写 evidence 反哺信号]
        C7[清 CURRENT 若指向它]
    end

    subgraph Archive[".archive/ 归档区"]
        AR1[INDEX.md<br/>L1: 一行一 feature]
        AR2[NNN-name-date/<br/>spec/plan/tasks/verify]
        AR3[NNN-name-date/<br/>shipped-meta.json]
    end

    subgraph Constitution["宪章 evidence"]
        E1[constitution-mode.evidence.md]
        E2[Feature 反哺信号区]
    end

    subgraph Future["未来 feature 工作"]
        F1["/dev-flow-specify 新需求"]
        F2["L2: search-archive<br/>关键词匹配命中"]
        F3["提示用户:<br/>历史做过相关 feature"]

        F4["/dev-flow-constitution refresh-evidence"]
        F5["L3: 分析高频反哺信号<br/>≥3 次出现"]
        F6["候选升级为<br/>🔒/📋 宪章规则"]
    end

    Live ==> CMD
    CMD --> AR1 & AR2 & AR3
    CMD --> E2

    F1 -.读.-> AR1
    F1 --> F2 --> F3

    F4 -.读.-> E2
    F4 --> F5 --> F6

    classDef live fill:#d5e8d4,stroke:#82b366,color:#000
    classDef cmd fill:#fff2cc,stroke:#d6b656,color:#000
    classDef arch fill:#dae8fc,stroke:#6c8ebf,color:#000
    classDef const fill:#ffe6cc,stroke:#d79b00,color:#000
    classDef future fill:#e1d5e7,stroke:#9673a6,color:#000

    class A1,A2,A3,A4,A5 live
    class C1,C2,C3,C4,C5,C6,C7 cmd
    class AR1,AR2,AR3 arch
    class E1,E2 const
    class F1,F2,F3,F4,F5,F6 future
```

**三层各自的角色**：
- **L1 索引**（INDEX.md）—— 被动记录，grep 可查
- **L2 检索**（search-archive） —— 新 specify 时主动提醒"过去做过相似的"
- **L3 反哺**（evidence 反哺信号 → refresh-evidence 浮现） —— 模式累积成规则

---

## 图 4：scripts 与 hook 的依赖关系

```mermaid
graph LR
    subgraph SCRIPTS["dev-flow/scripts/"]
        COMMIT_SH["commit.sh<br/><br/>format_commit_msg<br/>parse_commit_msg<br/>match_pattern<br/>+ CLI dev-flow-commit"]
        STATE_SH["state.sh<br/><br/>resolve_nnn<br/>list_in_progress<br/>detect_ambiguous_resume<br/>record_active<br/>gate_check/gate_write<br/>set_current<br/>constitution_status<br/>archive_feature<br/>list_archived<br/>search_archive"]
    end

    subgraph HOOK["dev-flow/hooks/"]
        GATE_HOOK["gate-enforcement.sh<br/>PreToolUse on git commit/push"]
    end

    subgraph SKILLS["phase SKILL.md (调 CLI)"]
        S_SPEC["dev-flow-specify<br/>→ resolve-nnn<br/>→ search-archive"]
        S_IMPL["dev-flow-implement<br/>→ resolve-nnn<br/>→ detect-ambiguous-resume<br/>→ gate-check<br/>→ commit (test/feat/refactor/fix)<br/>→ record-active"]
        S_VERIFY["dev-flow-verify<br/>→ resolve-nnn<br/>→ detect-ambiguous-resume<br/>→ gate-check<br/>→ gate-write<br/>→ record-active"]
        S_CONST["dev-flow-constitution<br/>→ (refresh-evidence 时分析<br/>     evidence 反哺信号)"]
        S_STATUS["dev-flow-status<br/>→ list-in-progress<br/>→ list-archived<br/>→ search-archive<br/>→ constitution-status<br/>→ set-current"]
    end

    GATE_HOOK -.source.-> COMMIT_SH
    GATE_HOOK -.source.-> STATE_SH

    S_SPEC ==> STATE_SH
    S_IMPL ==> COMMIT_SH
    S_IMPL ==> STATE_SH
    S_VERIFY ==> STATE_SH
    S_CONST -.可选.-> STATE_SH
    S_STATUS ==> STATE_SH

    classDef script fill:#ffe6cc,stroke:#d79b00,stroke-width:2px,color:#000
    classDef hook fill:#f8cecc,stroke:#b85450,stroke-width:2px,color:#000
    classDef skill fill:#d5e8d4,stroke:#82b366,color:#000

    class COMMIT_SH,STATE_SH script
    class GATE_HOOK hook
    class S_SPEC,S_IMPL,S_VERIFY,S_CONST,S_STATUS skill
```

**关键设计**：
- **格式只在 commit.sh 定义**：改 commit message 格式只动 `format_commit_msg` + `parse_commit_msg`，hook 通过 source 自动跟上
- **状态只在 state.sh 定义**：闸门读写 / NNN 解析 / 归档 / 反哺逻辑都集中
- **hook 是兜底**：用户绕过脚本直接 `git commit -m` 时，hook source 同一份 commit.sh 解析逻辑做拦截

---

## 图 5：产物结构

```mermaid
graph TD
    ROOT[".claude/specs/"]

    ROOT --> CURRENT["CURRENT<br/>一行 NNN 指针"]
    ROOT --> CONST_DIR
    ROOT --> ACTIVE["NNN-feature-name/<br/>(活 feature)"]
    ROOT --> ARCHIVE_DIR[".archive/<br/>(已 ship)"]

    subgraph CONST_DIR["宪章（项目主 spec）"]
        CONST_B["constitution-backend.md<br/>+ .evidence.md"]
        CONST_F["constitution-frontend.md<br/>+ .evidence.md"]
    end

    subgraph ACTIVE["活 feature 目录"]
        A_DECISION["决策产物（入 git）<br/><br/>spec.md / plan.md<br/>tasks.md（含 TDD 证据 + 修复历史）<br/>verify.md"]
        A_STATE[".state/<br/>gate-{1,2,3}-approved<br/>last-active"]
        A_REPORT_SUM["test-reports/summary.md<br/>history.md（入 git）"]
        A_REPORT_RAW["test-reports/surefire/<br/>coverage/ · e2e/<br/>(过程产物 · .gitignore)"]
        A_QA_SUM["qa-evidence/qa-report.md<br/>design-review.md（入 git）"]
        A_QA_RAW["qa-evidence/screenshots/<br/>lighthouse.json<br/>(过程产物 · .gitignore)"]
    end

    subgraph ARCHIVE_DIR["归档区"]
        AR_INDEX["INDEX.md<br/>一行一个已 ship feature"]
        AR_DIR["NNN-name-YYYY-MM-DD/<br/>spec/plan/tasks/verify<br/>+ shipped-meta.json"]
    end

    classDef decision fill:#d5e8d4,stroke:#82b366,color:#000
    classDef state fill:#dae8fc,stroke:#6c8ebf,color:#000
    classDef raw fill:#f5f5f5,stroke:#999,stroke-dasharray: 5 5,color:#000
    classDef archive fill:#fff2cc,stroke:#d6b656,color:#000
    classDef const fill:#ffe6cc,stroke:#d79b00,color:#000

    class A_DECISION,A_REPORT_SUM,A_QA_SUM decision
    class A_STATE state
    class A_REPORT_RAW,A_QA_RAW raw
    class AR_INDEX,AR_DIR archive
    class CONST_B,CONST_F const
```

**入 git 分级**（实线 = 入 git；虚线 = 过程产物，加 `.gitignore`）：
- ✅ **决策产物**：spec / plan / tasks（含 TDD 证据 + 修复历史） / verify
- ✅ **状态文件**：`.state/*` 全部入 git（很小但很重要）
- ✅ **报告摘要**：`summary.md` / `history.md` / `qa-report.md` / `design-review.md`
- ❌ **过程产物**（不入 git）：surefire XML 树 / coverage HTML 树 / e2e 报告 / screenshots PNG / lighthouse JSON

`.gitignore` 建议：
```gitignore
.claude/specs/*/test-reports/**/surefire/
.claude/specs/*/test-reports/**/coverage/
.claude/specs/*/test-reports/**/e2e/
.claude/specs/*/qa-evidence/screenshots/
.claude/specs/*/qa-evidence/lighthouse.json
```

归档后整个 feature 目录 `mv` 进 `.archive/<NNN-name>-<date>/`，活目录立刻清空。

---

## 维护本文档的时机

- 新增 / 删除 phase skill
- 改了某 phase 调用的第三方 skill
- scripts/ 加 / 删 子命令
- 闸门 / 强制人审触发条件改动
- 归档机制或反哺逻辑变化
