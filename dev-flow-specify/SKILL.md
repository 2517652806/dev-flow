---
name: dev-flow-specify
description: "dev-flow 流水线 Phase 1：需求分析。把用户的一句话需求转成结构化的 spec.md（用户故事 / 验收标准 / 明确不做）。只写 what 和 why，不写技术方案。完成后写状态文件，提示用户下一步跑 /dev-flow-plan，不自动调下一阶段。Use when asked to '开一个新 feature'、'/dev-flow-specify'、'需求分析'。args = 必需的一句话需求文本。"
---

# dev-flow-specify — Phase 1：需求分析

借鉴 spec-kit 的 `/speckit.specify`：**只写 what 和 why，不写 how 和 tech**。

**本 skill 独立运行——会话边界即闸门。完成后不会自动调下一阶段。**

## 何时启动

- 用户开始一个新 feature
- 用户描述了一个未拆解的功能需求
- `/dev-flow-specify <一句话需求>`

## Step 0 — 启动时必做

1. **解析 args**：args 必须有内容（一句话需求）。空 args → 报错提示用法
2. **历史 feature 检索（archive 相似度提醒）**：从需求文本抽 2-3 个关键名词（如"导出"、"Excel"、"订单"），逐个跑：
   ```bash
   bash .claude/skills/dev-flow/scripts/state.sh search-archive "<关键词>"
   ```
   任一命中 → **暂停**，把结果给用户看，问：
   ```
   🔍 历史归档里发现相关 feature：
     <stdout 列表>

   是不是和这次需求重叠？要不要先看 .archive/<NNN>/spec.md 再继续？
     - "看一下" → 你读对应 spec.md / plan.md 摘要给用户
     - "继续" → 进 Step 3
     - "停" → 退出 specify
   ```
   都不命中（或无 .archive 目录）→ 静默继续，不影响新项目
3. **嗅探 mode**：
   - cwd 含后端标记（pom.xml / package.json 含 express 等）→ backend
   - cwd 含前端标记（package.json 含 vue/react 等）→ frontend
   - 两者都有 → fullstack
   - 都没 → 在对话里问用户
4. **检查对应宪章是否存在**：
   - backend mode → `.claude/specs/constitution-backend.md` 必须存在
   - frontend mode → `.claude/specs/constitution-frontend.md` 必须存在
   - fullstack → 两份都要
   - 缺失 → **停止**，提示用户："对应模式的宪章不存在。先跑 `/dev-flow-constitution <mode>` 建立宪章"
5. **分配 Feature ID**：
   - 列出 `.claude/specs/` 下已有的 `NNN-*` 目录（**含 `.archive/*` 里的 NNN**），取最大编号 +1
   - 若都不存在，从 `001` 开始
   - Feature 名用 kebab-case，从需求中提取关键词（例如"加一个用户导出 Excel 的功能" → `005-user-export-excel`）
6. **创建目录**：`mkdir -p .claude/specs/<NNN-feature-name>/.state/`
7. **写 CURRENT 指针**：`.claude/specs/CURRENT` 内容 = `<NNN-feature-name>`
8. **加载共享资源**：
   - `.claude/skills/dev-flow/templates/spec.md` 模板
   - `.claude/skills/dev-flow/modes/<mode>.md` mode 速查（供领域知识背景）

## 调用的 superpowers

```
Skill(skill="superpowers:brainstorming", args="<用户给的一句话需求>")
```

`brainstorming` 会探索用户意图、需求、设计——产物用来填充 spec.md。

## 工作步骤

1. **跑 brainstorming**：让 superpowers:brainstorming 把意图问清楚（用户画像、核心场景、边界、非目标）
2. **写 spec.md**：把 brainstorming 的产物**直接写进** `.claude/specs/<NNN>/spec.md`（不要让 superpowers 自己另存）
3. **自检**：spec.md 必须包含全部章节，且每章不为空

## spec.md 必须有的章节（按 templates/spec.md）

- **Feature 标题 + 一句话目标**
- **背景 / 现状**：当前流程是什么，痛点在哪
- **用户故事**：As a ... I want ... So that ...（至少 3 条）
- **验收标准**：可勾的清单，每条必须可验证
- **明确不做（Out of Scope）**：列出本期不做的事，避免后面方案膨胀
- **依赖与前置**
- **未决问题**：需要业务/产品确认的开放点

## 退出动作

1. **闸门 ①（advisory）**：把 spec.md 摘要给用户：

```
✅ Phase 1 完成 — `.claude/specs/<NNN>/spec.md`

【需求一句话】<spec.md 的 Goal 行>
【Mode】<backend / frontend / fullstack>
【用户故事】<count> 条，关键 3 条：
  - ...
  - ...
  - ...
【验收标准】<count> 条
【明确不做】<out-of-scope 关键点>

🚪 需求确认无误？
  - 回复 "继续 / 通过 / OK" → 我写 gate-1-approved 状态文件
  - 回复 "改 XXX" → 我直接改 spec.md
  - 回复 "停" → 流水线暂停，spec.md 已落盘
```

2. **用户明确肯定后**：
   - 写状态文件 `.claude/specs/<NNN>/.state/gate-1-approved`（内容："YYYY-MM-DD 用户确认"）
   - print 总结：
     ```
     ✅ dev-flow-specify 完成
     - 产物：<WORKDIR>/.claude/specs/<NNN>/spec.md
     - CURRENT 已指向：<NNN-feature-name>
     - gate-1-approved 已写
     
     下一步：跑 `/dev-flow-plan` 进入技术方案设计阶段
     ```
     - **若走了独立 worktree**（`WORKDIR` 非 `.`），下一步提示改为（后续阶段在 worktree 里继续，可与主工作区并行）：
       ```
       ✅ spec.md 已写入 worktree：<WORKDIR>（分支 dev-flow/<NNN-name>）
       下一步（新终端里继续，可与主工作区并行）：
         cd <WORKDIR> && claude
         然后 /dev-flow-plan
       ```

3. **用户未明确肯定**：**不写**状态文件；不调下一 skill；等用户下次操作

4. **不要**自动调用 `/dev-flow-plan` 或任何后续 skill——会话边界即闸门

## 禁忌

- ❌ 在 spec.md 里写技术选型（"用 MyBatis 写一个 mapper"）→ 那是 Phase 2 的事
- ❌ 在 spec.md 里写代码片段
- ❌ 没问清需求就往前推：宁可多问两轮也别拍脑袋
- ❌ 把"可能要"、"以后再说"塞进验收标准
- ❌ 未明确肯定就写 gate-1-approved（伪造闸门状态）
- ❌ 完成后自动调下一 skill
