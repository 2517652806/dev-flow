---
name: dev-flow-plan
description: "dev-flow 流水线 Phase 2：技术方案。基于 spec.md 设计架构 / 影响面 / API 契约 / 数据流，强制 100% 覆盖宪章 🔒 条款的合规表。Spec 决定 what，Plan 决定 how。完成后写状态文件，提示下一步跑 /dev-flow-tasks，不自动调下一阶段。Use when asked to '设计技术方案'、'/dev-flow-plan'，或 spec.md 已通过闸门 ① 后续做方案。args = 可选的 <NNN> 覆盖 CURRENT 指针。"
---

# dev-flow-plan — Phase 2：技术方案

借鉴 spec-kit 的 `/speckit.plan`：**spec 决定 what，plan 决定 how**。

**本 skill 独立运行——会话边界即闸门。完成后不会自动调下一阶段。**

## 何时启动

- spec.md 已通过用户确认（闸门 ①）
- 用户准备好开始技术设计
- `/dev-flow-plan [NNN]`

## Step 0 — 启动时必做

1. **解析 args**：
   - 有 `<NNN>` 参数 → 用参数
   - 无参数 → 读 `.claude/specs/CURRENT`
   - 都没有 → 报错："找不到当前 feature。请用 `/dev-flow-specify <需求>` 开新 feature，或 `/dev-flow-status switch <NNN>` 切到已有 feature"
2. **校验前置产物**：
   - `.claude/specs/<NNN>/spec.md` 必须存在 → 否则报错提示先跑 `/dev-flow-specify`
   - `.claude/specs/<NNN>/.state/gate-1-approved` 必须存在 → 否则报错"spec.md 未通过 gate-1，请先确认 spec"
3. **嗅探 mode**：从 spec.md 元信息读 Mode 字段（spec 阶段已固化）；若不一致，对话里问用户
4. **加载共享资源**：
   - 宪章 rules（按 mode）：`.claude/specs/constitution-<mode>.md`（fullstack 两份都读）
   - 宪章 evidence **不读**（Phase 2 不需要）
   - mode 速查：`.claude/skills/dev-flow/modes/<mode>.md`
   - plan 模板：`.claude/skills/dev-flow/templates/plan.md`
5. **检查 CLAUDE.md 中的强制工具**：
   - 有 GitNexus → 后续 Symbol 影响分析必须跑
   - 有 db-ops / ship 等 → 合规表里列

## 调用的 superpowers

```
Skill(skill="superpowers:writing-plans", args="读 .claude/specs/<NNN>/spec.md，写技术方案到 plan.md")
```

可选追加：
```
Skill(skill="plan-eng-review", args=".claude/specs/<NNN>/plan.md")   # 工程评审
Skill(skill="codex", args="challenge .claude/specs/<NNN>/plan.md")    # 对抗评审
```

## 工作步骤

1. **读 spec.md**：把需求和验收标准吃透
2. **读对应宪章**：把 🔒 条款和 📋 条款列出来备用
3. **读 mode 文件**：拿到本 mode 的技术栈、命令、关键目录
4. **backend mode + 项目有代码图谱工具**：对每个**预计会改的 symbol** 跑影响分析（例如 `gitnexus_impact({target: "X", direction: "upstream"})`），把 blast radius 记下来
5. **跑 writing-plans**：让它输出技术方案
6. **数 🔒 条款总数**：`grep -cE '^\s*[0-9]+\.\s*🔒' .claude/specs/constitution-<mode>.md` —— 这是合规表必须有的最少行数
7. **写 plan.md**：把内容直接写进 `.claude/specs/<NNN>/plan.md`

## plan.md 必须有的章节

- **元信息**（基于 spec / mode / 创建日期）
- **架构选型一句话**
- **影响面**（4 个子表，见下方"影响面四层"）
- **宪章合规**（强约束！见下方）
- **数据流图**（文字版）
- **API 契约**（如涉及）
- **数据库变更**（如涉及）
- **边界与异常**
- **测试策略**
- **风险与回滚**
- **预计任务数**

详见 `.claude/skills/dev-flow/templates/plan.md`。

## 影响面四层（必填）

写 plan.md 时**逐个**生成下列四个子表：

### 第 1 层 — Symbol 影响（backend 必填）

对每个**要改的** Java symbol：

```
gitnexus_impact({target: "<class>.<method>", direction: "upstream"})
```

填进 plan.md "Symbol 影响分析"表：symbol / 调用方数量 / 风险等级 / 处理方式。

HIGH / CRITICAL 风险必须用红字提示。

### 第 2 层 — 测试影响（必填）

> 这层 dev-flow-implement 会用来"智能跑测试"加速迭代——只跑受影响的测试。

**生成方式**：
- backend：对每个 symbol 跑 `gitnexus_impact` 后过滤出 caller 名字含 `Test` 的（命名约定 `*Test.java` / `*IT.java`）
- frontend（项目有 vitest 时）：grep `src/**/*.spec.ts` 中 import 了被改文件的清单

填进 plan.md "测试影响"表：测试名 / 触发原因 / 验证命令（含 `-Dtest=` 参数列表）。

**输出还要给出"智能跑测试命令"**——把所有受影响测试拼成一个命令：
```bash
mvn test -Dtest='Test1,Test2,Test3'
```

implement 期会优先用这个加速；verify 期跑全量。

### 第 3 层 — 数据影响（涉及 DDL / 字段改动时必填）

> 改字段 / 加表 / 改索引时填。

**生成方式**（grep 系列）：
```bash
# 找引用某表的 mapper XML
grep -l "from\s\+<table>\|<table>\s\|JOIN\s\+<table>" young/src/main/resources/mapper/*.xml

# 找 JPA entity 用了该表
grep -lE "@Table\(name\s*=\s*\"<table>\"" young/src/main/java -r

# 找前端类型定义引用了该字段
grep -rE "\b<field>\b" young-front-admin/src/api/**/type.ts
```

填进 plan.md "数据影响"表：DB 对象 / 改动 / 引用方（mapper XML / JPA / 前端类型）。

迁移脚本 + 回滚脚本必须写出来（实际执行走 `db-ops` skill）。

### 第 4 层 — 跨端影响（改 backend API 时必填）

> 改 API 路径 / 请求 / 响应字段时填。

**生成方式**：
```bash
# grep 前端调用了该 endpoint
grep -rnE "['\"]/<endpoint-path>" young-front-admin/src/api -l
grep -rnE "['\"]/<endpoint-path>" young-front-admin/src/views -l

# grep TS 类型定义引用了改动的响应字段
grep -rE "\b<field-name>\b:" young-front-admin/src/api/**/type.ts
```

填进 plan.md "跨端影响"表：后端改动 / 前端文件 / 前端函数 / 影响。

仅 backend 改动不影响 API 契约时（纯重构 service 内部逻辑），表填 "无跨端影响"。

## 合规表强约束（防 silent skip）

**plan.md 的"宪章合规"章节必须包含宪章中所有 🔒 条款，不允许 silent skip**。

写之前：

1. 数 🔒 条款总数 N（Step 0 已做）
2. **plan.md 合规表必须有恰好 N 行 🔒 条款**——少一行都不允许
3. 每行三列必填：
   - 章/条 + 条款摘要
   - 涉及/不涉及（✅ / N/A）
   - 满足方式 / N/A 理由（不涉及就写 "本 feature 不触达该领域 + 一句理由"）
4. 📋 条款覆盖建议但不强制——能列就列

Fullstack 项目要写两份合规表（backend + frontend）。

## 退出动作

1. **闸门 ②（advisory）**：摘要给用户：

```
✅ Phase 2 完成 — `.claude/specs/<NNN>/plan.md`

【架构选型】<plan.md 的 Architecture 一句话>
【需要改的文件】<count> 个，关键路径：
  - <path>
【影响面 4 层】
  - Symbol：HIGH × N, MEDIUM × N, LOW × N
  - 测试影响：<count> 个测试受影响（智能跑命令已生成）
  - 数据影响：<count> 个表 / <count> 个 mapper 引用 / 涉及 DDL: 是 / 否
  - 跨端影响：<count> 个前端文件需联动（fullstack only）
【宪章合规】
  🔒 不可协商：<X>/<Y> 通过  ← 若有违反则用 🚨 红字
  📋 约定：<X>/<Y> 通过      ← 若有违反则用 ⚠️ 黄字
  涉及条款：第 X / Y / Z 章
【主要风险】
  - ...
【预计任务数】<tasks 预估>

🚪 方案可以？
  - 回复 "继续 / 通过 / OK" → 我写 gate-2-approved 状态文件
  - 回复 "调整 XXX" → 我改 plan.md
  - 回复 "/codex" → 让 codex 做对抗评审
```

**🚨 RED ALERT 规则**：合规表有 🔒 条款违反且未走豁免流程时，摘要顶部用红字横幅：

```
🚨🚨🚨 RED ALERT — 🔒 不可协商条款违反 🚨🚨🚨

违反条款：
  - 第 X 章 第 Y 条：<条款文本>
    本方案违反原因：...
    建议处置：
      [a] 改方案让其合规
      [b] 走 /dev-flow-constitution 修订宪章
      [c] 写例外条款 + 跟踪 issue + 最迟修复期限

⛔ 必须解决 🔒 违反才能 gate-2-approved
```

📋 违反不阻塞，但要黄字列出，询问用户是否豁免。

2. **用户明确肯定后**：
   - 写 `.claude/specs/<NNN>/.state/gate-2-approved`
   - print 总结：
     ```
     ✅ dev-flow-plan 完成
     - 产物：.claude/specs/<NNN>/plan.md
     - gate-2-approved 已写
     
     下一步：跑 `/dev-flow-tasks` 进入任务拆解阶段
     ```

3. **不要**自动调用 `/dev-flow-tasks`——会话边界即闸门

## 与 spec-kit 的差异

spec-kit 把 plan.md / research.md / contracts/ 分成多个文件。本流水线**简化合并到一个 plan.md**。

## 禁忌

- ❌ plan 里只写"用 service 调 mapper"——必须具体到类名、方法名
- ❌ 跳过 gitnexus_impact（backend mode + 项目有代码图谱工具时）
- ❌ 在 plan.md 里塞代码（伪代码可以，真实现留给 implement）
- ❌ HIGH/CRITICAL 风险静默通过
- ❌ 合规表少写 🔒 条款（silent skip 是被明确禁止的）
- ❌ 未明确肯定就写 gate-2-approved
- ❌ 完成后自动调下一 skill
