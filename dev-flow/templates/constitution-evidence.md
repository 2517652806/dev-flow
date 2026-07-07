# Constitution Evidence — <项目名> (<mode>)

> 配套 `constitution-<mode>.md` 的扫描证据快照。Phase 0 时由 dev-flow 扫码生成，可由 `/dev-flow constitution refresh-evidence` 周期更新。

## last-scan-date: YYYY-MM-DD
## last-scan-by: <user / auto / dev-flow>
## scan-tool: <grep / gitnexus / 自定义脚本>

---

## [E1.1] <规则简称>

- **对应规则**：第一章 第 1 条
- **扫描命令**：`grep -r "<pattern>" <path>`
- **当时结果**：<命中数 + 关键统计>
- **代表文件清单**（前 N 个）：
  - `path/to/file1`
  - `path/to/file2`
  - ...
- **观察到的例外 / 不一致**：<如有>

## [E1.2] ...

## [E2.1] ...

---

## 规则覆盖核对

> Phase 0 完成后必查：rules 文件每条 `[E*.*]` 引用都能在本文件找到。
> 命令：`grep -oE '\[E[0-9]+\.[0-9]+\]' .claude/specs/constitution-<mode>.md | sort -u > rules.refs`
> 然后比对：`grep -oE '^## \[E[0-9]+\.[0-9]+\]' .claude/specs/constitution-<mode>.evidence.md | sort -u > evidence.defs`
> diff 应为空。

## 刷新策略

- **rules 改动**（新增 / 删除 / 措辞）→ 由 `/dev-flow constitution` 主流程同步更新对应 evidence 段
- **代码演化** → 由 `/dev-flow constitution refresh-evidence` 定期 re-scan（建议 ≥ 90 天）
- 刷新时把 `last-scan-date` 更新；若发现某条规则的证据已经不成立（例如曾经 80 controller 用 JsonData 现在变成 40 / 80）→ 提示用户去 rules 文件审阅是否还应保留该规则

## 修订记录

| 日期 | scan-by | 改动摘要 |
|---|---|---|
| YYYY-MM-DD | auto | 首次建立 |
