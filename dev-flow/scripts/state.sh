#!/usr/bin/env bash
#
# dev-flow 状态工具 —— NNN 解析 / in-progress 检测 / 闸门读写 / last-active 记录
#
# 两种使用方式：
#
# 1) CLI（skill 文档默认用法）：
#      bash state.sh resolve-nnn [<arg>]           # 解析 NNN：arg > CURRENT > 错；stdout=NNN
#      bash state.sh list-in-progress              # 列出所有有未完成 tasks 的 feature；stdout 每行 NNN
#      bash state.sh detect-ambiguous-resume <NNN> # 不明确时 stderr 给提示；stdout=ok | ambiguous
#      bash state.sh record-active <NNN> <phase>   # 把 phase + 时间戳记到 .state/last-active
#      bash state.sh gate-check <NNN> <num> <file> # 闸门检查；返回 0=通过 / 1=阻塞（仅当 file 存在）
#      bash state.sh gate-write <NNN> <num> [msg]  # 写 .state/gate-N-approved
#
# 2) 被 source（skill 间复用，少 fork 一层 bash）：
#      source path/to/state.sh
#      resolve_nnn ""         # 返回值由 echo 出 stdout 拿
#
# 失败约定：函数失败时返回非零，并往 stderr 写一行原因；不退出整个进程（让调用方决定）

set -uo pipefail

# 不开 -e，因为函数会用返回值表达成败、调用方做判断

# =============================================================
# 配置
# =============================================================

SPECS_DIR="${SPECS_DIR:-.claude/specs}"

# =============================================================
# 基础解析
# =============================================================

# 解析 NNN，按 arg > CURRENT > 错 的优先级
# 用法：resolve_nnn "$1" → echo NNN，失败时返回非零
resolve_nnn() {
  local arg="${1:-}"
  local nnn=""

  if [ -n "$arg" ]; then
    nnn="$arg"
  elif [ -f "$SPECS_DIR/CURRENT" ]; then
    nnn=$(head -1 "$SPECS_DIR/CURRENT" | tr -d '[:space:]')
  fi

  if [ -z "$nnn" ]; then
    echo "❌ state.sh: 找不到 NNN（没传参数，也没有 $SPECS_DIR/CURRENT）" >&2
    return 1
  fi

  # 容错：用户传 "005-user-export" 或 "005" 都接受，统一返回完整目录名
  if [ -d "$SPECS_DIR/$nnn" ]; then
    echo "$nnn"
    return 0
  fi

  local matched
  matched=$(find "$SPECS_DIR" -maxdepth 1 -type d -name "${nnn}-*" \
              -exec basename {} \; 2>/dev/null | head -1)
  if [ -n "$matched" ]; then
    echo "$matched"
    return 0
  fi

  echo "❌ state.sh: feature 目录不存在（NNN=$nnn）" >&2
  return 1
}

# =============================================================
# in-progress 检测
# =============================================================

# 判断单个 feature 是否 in-progress：有 tasks.md 且仍有未完成 task
# 用法：is_in_progress <NNN-feature-name> → 返回 0 in-progress / 1 不是
is_in_progress() {
  local name="$1"
  local tasks_file="$SPECS_DIR/$name/tasks.md"
  [ -f "$tasks_file" ] || return 1

  # gate-3-approved 存在视为 ship-ready，不算 in-progress
  if [ -f "$SPECS_DIR/$name/.state/gate-3-approved" ]; then
    return 1
  fi

  # tasks.md 含 "⏳" 或 "in_progress" 或 "pending" → 仍有未完成
  if grep -qE '⏳|in_progress|pending' "$tasks_file"; then
    return 0
  fi
  # 没有任何完成标记且没有未完成标记 → 当作 in-progress（刚拆完 tasks 还没动）
  if ! grep -qE '✅|completed' "$tasks_file"; then
    return 0
  fi
  return 1
}

# 列出所有 in-progress feature；stdout 一行一个完整目录名
list_in_progress() {
  [ -d "$SPECS_DIR" ] || return 0
  local name
  while IFS= read -r dir; do
    name=$(basename "$dir")
    # 只接受 NNN-xxx 形式
    echo "$name" | grep -qE '^[0-9]+-' || continue
    if is_in_progress "$name"; then
      echo "$name"
    fi
  done < <(find "$SPECS_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)
}

# 不明确的 resume 时往 stderr 写提示；stdout 输出 "ok" 或 "ambiguous"
# 用法：detect_ambiguous_resume <resolved-NNN-name>
detect_ambiguous_resume() {
  local resolved="$1"

  local in_progress
  in_progress=$(list_in_progress)
  local count
  count=$(echo "$in_progress" | grep -c . || true)

  # 0 个 in-progress → resolved 是新的 / 已完成的，不算 ambiguous
  if [ "$count" -eq 0 ]; then
    echo ok
    return 0
  fi

  # 1 个 in-progress 且就是 resolved → 完美匹配
  if [ "$count" -eq 1 ] && [ "$in_progress" = "$resolved" ]; then
    echo ok
    return 0
  fi

  # 否则：ambiguous
  echo ambiguous
  {
    echo "⚠️ dev-flow: 当前要操作的 feature 不明确"
    echo "   resolved（arg / CURRENT 推断）：$resolved"
    echo "   检测到 $count 个 in-progress feature："
    echo "$in_progress" | sed 's/^/     - /'
    echo ""
    echo "   建议显式给参数：/dev-flow-<phase> <NNN>"
    echo "   或先切 CURRENT：bash .claude/skills/dev-flow/scripts/state.sh set-current <NNN>"
  } >&2
  return 0
}

# =============================================================
# 闸门读写
# =============================================================

# 闸门检查：仅当 product_file 存在且 gate-N-approved 缺失时返回 1
# 用法：gate_check <NNN-name> <gate-num> <product-file>
gate_check() {
  local name="$1" num="$2" product="$3"
  local feature_dir="$SPECS_DIR/$name"
  local state_dir="$feature_dir/.state"

  if [ -f "$feature_dir/$product" ] && [ ! -f "$state_dir/gate-${num}-approved" ]; then
    {
      echo "❌ dev-flow gate enforcement: $product 存在但闸门 ${num} 未通过"
      echo "   feature: $name"
      echo "   缺失文件: $state_dir/gate-${num}-approved"
    } >&2
    return 1
  fi
  return 0
}

# 闸门写入：touch + 写入一行内容（日期 + 可选原因）
gate_write() {
  local name="$1" num="$2" msg="${3:-用户确认}"
  local state_dir="$SPECS_DIR/$name/.state"
  mkdir -p "$state_dir"
  printf '%s %s\n' "$(date +%Y-%m-%d)" "$msg" > "$state_dir/gate-${num}-approved"
}

# =============================================================
# last-active 记录
# =============================================================

# 写一行 phase + 时间戳到 .state/last-active
# 用法：record_active <NNN-name> <phase>
# 文件累加一行（保留历史，方便排查）；调用方一般不直接读，靠 dev-flow-status 展示
record_active() {
  local name="$1" phase="$2"
  local state_dir="$SPECS_DIR/$name/.state"
  mkdir -p "$state_dir"
  printf '%s %s\n' "$(date +%Y-%m-%dT%H:%M:%S)" "$phase" >> "$state_dir/last-active"
}

# =============================================================
# CURRENT 切换
# =============================================================

set_current() {
  local arg="$1"
  local resolved
  resolved=$(resolve_nnn "$arg") || return 1
  printf '%s\n' "$resolved" > "$SPECS_DIR/CURRENT"
  echo "✅ CURRENT → $resolved"
}

# =============================================================
# 归档：把已 ship 的 feature 移到 .archive/，写 INDEX.md + shipped-meta.json
# =============================================================

ARCHIVE_DIR="$SPECS_DIR/.archive"
INDEX_FILE="$ARCHIVE_DIR/INDEX.md"

# 内部：从 spec.md 抽一句话目标
_extract_goal() {
  local spec="$1"
  [ -f "$spec" ] || { echo "(no spec.md)"; return; }
  # 找 "## 目标" / "## Goal" / 第一行 # 标题后的第一段
  local goal
  goal=$(awk '
    /^##[[:space:]]*(目标|Goal|一句话)/ { flag=1; next }
    flag && /^[^#[:space:]]/ { print; exit }
  ' "$spec" | head -1 | tr -d '\r')
  [ -n "$goal" ] || goal=$(grep -E '^[^#]' "$spec" | head -1 | tr -d '\r')
  echo "${goal:-(no goal)}"
}

# 内部：从 plan.md 抽涉及的 symbol / 文件
_extract_impact() {
  local plan="$1"
  [ -f "$plan" ] || { echo ""; return; }
  # 在"## 影响面"或"Symbol 影响"块下抽 .java / .ts / .vue / .go 等文件路径
  grep -oE '[A-Za-z_/][A-Za-z0-9_/.-]*\.(java|kt|ts|tsx|vue|go|py|rb|cs|js|jsx|sql)\b' "$plan" \
    | sort -u | head -8 | tr '\n' ',' | sed 's/,$//'
}

# 内部：往宪章 evidence.md 末尾追加反哺信号
_append_evidence_feedback() {
  local mode="$1" nnn_name="$2" goal="$3" impact="$4" date="$5"
  local evidence="$SPECS_DIR/constitution-${mode}.evidence.md"
  [ -f "$evidence" ] || return 0   # 没 evidence 就跳过

  # 如果还没有"feature 反哺信号"区，加一节
  if ! grep -q '^## Feature 反哺信号' "$evidence"; then
    printf '\n## Feature 反哺信号（待 refresh-evidence 时分析）\n\n' >> "$evidence"
  fi

  cat >> "$evidence" <<EOF

### ${date} — 来自 ${nnn_name}
- **目标**：${goal}
- **涉及**：${impact:-(无文件信号)}
EOF
}

# 归档主流程：state.sh archive <NNN>
archive_feature() {
  local arg="${1:-}"
  local nnn_name
  nnn_name=$(resolve_nnn "$arg") || return 1

  local feature_dir="$SPECS_DIR/$nnn_name"
  local state_dir="$feature_dir/.state"

  # 校验 gate-3-approved
  if [ ! -f "$state_dir/gate-3-approved" ]; then
    echo "❌ archive: $nnn_name 还没通过 gate-3（verify），不能归档" >&2
    echo "   先跑 /dev-flow-verify 走完闸门 ③" >&2
    return 1
  fi

  local today
  today=$(date +%Y-%m-%d)
  local archive_target="$ARCHIVE_DIR/${nnn_name}-${today}"

  if [ -d "$archive_target" ]; then
    echo "❌ archive: 目标目录已存在 $archive_target" >&2
    return 1
  fi

  mkdir -p "$ARCHIVE_DIR"

  # 抽取数据用于 meta.json + INDEX.md
  local goal impact mode
  goal=$(_extract_goal "$feature_dir/spec.md")
  impact=$(_extract_impact "$feature_dir/plan.md")
  # mode 从 spec.md 嗅探（约定 spec.md 元信息有 Mode: 行）
  mode=$(grep -iE '^[[:space:]]*[-*]?[[:space:]]*Mode[[:space:]]*[:：]' "$feature_dir/spec.md" 2>/dev/null \
         | head -1 | sed -nE 's/.*[:：][[:space:]]*([a-z]+).*/\1/p')
  mode="${mode:-unknown}"

  local task_count merge_commit pr_url
  task_count=$(grep -cE '^###[[:space:]]*T[0-9]+' "$feature_dir/tasks.md" 2>/dev/null || echo 0)
  # 尝试用 gh 拿 PR 信息（失败就空）
  merge_commit=$(gh pr view --json mergeCommit -q .mergeCommit.oid 2>/dev/null || echo "")
  pr_url=$(gh pr view --json url -q .url 2>/dev/null || echo "")

  # 1. 拷贝**核心产物**到归档区（过程产物 test-reports / qa-evidence 留活目录，随后一并删除）
  #    这样归档区永远轻盈（每个归档 ~50KB），活目录的几十 MB 二进制不会污染 .archive/
  mkdir -p "$archive_target/.state"
  for f in spec.md plan.md tasks.md verify.md intent.md; do
    [ -f "$feature_dir/$f" ] && cp "$feature_dir/$f" "$archive_target/"
  done
  # .state 全部拷贝（gate-N-approved / last-active 等都是关键状态痕迹，很小）
  if [ -d "$feature_dir/.state" ]; then
    cp -r "$feature_dir/.state/." "$archive_target/.state/"
  fi
  # 删整个活目录（含 test-reports / qa-evidence 过程产物，本地硬盘解放）
  rm -rf "$feature_dir"

  # 2. 写 shipped-meta.json
  cat > "$archive_target/shipped-meta.json" <<EOF
{
  "feature": "$nnn_name",
  "mode": "$mode",
  "shipped_at": "$(date +%Y-%m-%dT%H:%M:%S)",
  "merge_commit": "$merge_commit",
  "pr_url": "$pr_url",
  "task_count": $task_count,
  "goal": $(printf '%s' "$goal" | python3 -c 'import sys,json; print(json.dumps(sys.stdin.read()))' 2>/dev/null || printf '"%s"' "$goal"),
  "impact_files": "$impact"
}
EOF

  # 3. 追加 INDEX.md
  if [ ! -f "$INDEX_FILE" ]; then
    cat > "$INDEX_FILE" <<'EOF'
# Shipped Features Index

> 每行一个已归档 feature。grep 这个文件可以快速回顾历史。
> 决策产物（spec / plan / tasks / verify / intent / .state）保存在 `<NNN-feature-name>-<date>/`。
> 过程产物（test-reports / qa-evidence 等二进制 / HTML 报告）已在归档时一并清理，
> 详细测试历史靠 commit / git log 追溯。

| NNN | Feature | Ship Date | 一句话目标 | 涉及文件 | PR |
|-----|---------|-----------|-----------|---------|-----|
EOF
  fi
  # NNN 从 nnn_name 前缀抽
  local nnn_only="${nnn_name%%-*}"
  local feature_only="${nnn_name#*-}"
  local pr_short="${pr_url##*/}"
  printf '| %s | %s | %s | %s | %s | %s |\n' \
    "$nnn_only" "$feature_only" "$today" "$goal" "${impact:--}" "${pr_short:+#$pr_short}" \
    >> "$INDEX_FILE"

  # 4. 反哺宪章 evidence
  if [ "$mode" = "backend" ] || [ "$mode" = "frontend" ]; then
    _append_evidence_feedback "$mode" "$nnn_name" "$goal" "$impact" "$today"
  elif [ "$mode" = "fullstack" ]; then
    _append_evidence_feedback backend  "$nnn_name" "$goal" "$impact" "$today"
    _append_evidence_feedback frontend "$nnn_name" "$goal" "$impact" "$today"
  fi

  # 5. CURRENT 若指向它就清
  if [ -f "$SPECS_DIR/CURRENT" ] && [ "$(cat "$SPECS_DIR/CURRENT")" = "$nnn_name" ]; then
    rm "$SPECS_DIR/CURRENT"
    echo "   CURRENT 指针已清空（原本指向 ${nnn_name}）"
  fi

  echo "✅ archive: $nnn_name → .archive/${nnn_name}-${today}/"
  echo "   shipped-meta.json + INDEX.md 已更新"
  [ -n "$impact" ] && echo "   宪章 evidence 已追加反哺信号"
}

# 列出已归档 feature
list_archived() {
  [ -d "$ARCHIVE_DIR" ] || { echo "(尚无归档)"; return; }
  local d name
  find "$ARCHIVE_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null \
    | sort -r \
    | while read -r d; do
        name=$(basename "$d")
        echo "$name"
      done
}

# 搜归档：grep 关键词 in INDEX.md + .archive/*/spec.md
# 用法：search_archive <keyword>
search_archive() {
  local kw="$1"
  [ -n "$kw" ] || { echo "❌ 用法：search-archive <keyword>" >&2; return 1; }
  [ -d "$ARCHIVE_DIR" ] || { echo "(尚无归档可搜)"; return 0; }

  local matches_index matches_spec
  matches_index=$(grep -i -- "$kw" "$INDEX_FILE" 2>/dev/null | grep -E '^\|' || true)

  # spec.md 全文搜，但只返回包含关键词的目录名
  matches_spec=$(grep -ril -- "$kw" "$ARCHIVE_DIR"/*/spec.md 2>/dev/null \
                 | xargs -n1 dirname 2>/dev/null | xargs -n1 basename 2>/dev/null \
                 | sort -u || true)

  if [ -z "$matches_index" ] && [ -z "$matches_spec" ]; then
    echo "🔍 search-archive \"$kw\"：无匹配"
    return 0
  fi

  echo "🔍 search-archive \"$kw\" 命中："
  echo ""
  if [ -n "$matches_index" ]; then
    echo "【INDEX.md 行】"
    echo "$matches_index"
    echo ""
  fi
  if [ -n "$matches_spec" ]; then
    echo "【spec.md 全文匹配】"
    echo "$matches_spec" | sed 's/^/  - /'
    echo ""
    echo "建议先看：.claude/specs/.archive/<上面任一>/spec.md"
  fi
}

# =============================================================
# 宪章新陈代谢
# =============================================================

# 读宪章 evidence 文件的 last-scan 日期，返回距今天数
# 用法：constitution_age <mode>  (mode=backend|frontend)
# stdout：天数（整数）；找不到 evidence 时 stdout=- 返回非零
constitution_age() {
  local mode="$1"
  local evidence="$SPECS_DIR/constitution-${mode}.evidence.md"
  [ -f "$evidence" ] || { echo "-"; return 1; }

  # 找形如 "last-scan: 2026-02-15" 或 "last-scan-date: 2026-02-15" 的行
  local scan_date
  scan_date=$(grep -iE '^\s*(last[-_]scan(-date)?)\s*[:：]' "$evidence" \
              | head -1 \
              | sed -nE 's/.*[:：][[:space:]]*([0-9]{4}-[0-9]{2}-[0-9]{2}).*/\1/p')
  if [ -z "$scan_date" ]; then
    echo "-"; return 1
  fi

  # macOS 用 -j -f，Linux 用 -d；试两次
  local scan_epoch now_epoch
  scan_epoch=$(date -j -f '%Y-%m-%d' "$scan_date" +%s 2>/dev/null \
               || date -d "$scan_date" +%s 2>/dev/null \
               || echo "")
  if [ -z "$scan_epoch" ]; then echo "-"; return 1; fi

  now_epoch=$(date +%s)
  echo $(( (now_epoch - scan_epoch) / 86400 ))
}

# 输出某个宪章一行状态，含红黄字提示
# 用法：constitution_status <mode>
constitution_status() {
  local mode="$1"
  local rules="$SPECS_DIR/constitution-${mode}.md"
  local evidence="$SPECS_DIR/constitution-${mode}.evidence.md"

  if [ ! -f "$rules" ]; then
    printf 'constitution-%s.md          [不存在]\n' "$mode"
    return
  fi

  local age icon hint
  age=$(constitution_age "$mode")

  if [ "$age" = "-" ]; then
    icon="⚪"
    hint="evidence 缺失或无 last-scan 字段"
  elif [ "$age" -gt 180 ]; then
    icon="🔴"
    hint="距上次扫描 ${age} 天 — 立即 \`/dev-flow-constitution refresh-evidence\`"
  elif [ "$age" -gt 90 ]; then
    icon="🟡"
    hint="距上次扫描 ${age} 天 — 建议 \`/dev-flow-constitution refresh-evidence\`"
  else
    icon="✅"
    hint="距上次扫描 ${age} 天"
  fi

  printf '%s constitution-%s.md  %s\n' "$icon" "$mode" "$hint"
}

# =============================================================
# CLI（被 source 时跳过）
# =============================================================

if [ "${BASH_SOURCE[0]:-$0}" != "$0" ]; then
  return 0 2>/dev/null || true
fi

usage() {
  cat >&2 <<'EOF'
用法：
  bash state.sh resolve-nnn [<arg>]
  bash state.sh list-in-progress
  bash state.sh detect-ambiguous-resume <NNN>
  bash state.sh record-active <NNN> <phase>
  bash state.sh gate-check <NNN> <num> <product-file>
  bash state.sh gate-write <NNN> <num> [<msg>]
  bash state.sh set-current <NNN>
  bash state.sh constitution-status <mode>
  bash state.sh archive <NNN>
  bash state.sh list-archived
  bash state.sh search-archive <keyword>
EOF
  exit 2
}

[ $# -ge 1 ] || usage

cmd="$1"; shift

case "$cmd" in
  resolve-nnn)
    resolve_nnn "${1:-}"
    ;;
  list-in-progress)
    list_in_progress
    ;;
  detect-ambiguous-resume)
    [ $# -ge 1 ] || usage
    detect_ambiguous_resume "$1"
    ;;
  record-active)
    [ $# -ge 2 ] || usage
    record_active "$1" "$2"
    ;;
  gate-check)
    [ $# -ge 3 ] || usage
    gate_check "$1" "$2" "$3"
    ;;
  gate-write)
    [ $# -ge 2 ] || usage
    gate_write "$1" "$2" "${3:-}"
    ;;
  set-current)
    [ $# -ge 1 ] || usage
    set_current "$1"
    ;;
  constitution-status)
    [ $# -ge 1 ] || usage
    constitution_status "$1"
    ;;
  archive)
    archive_feature "${1:-}"
    ;;
  list-archived)
    list_archived
    ;;
  search-archive)
    [ $# -ge 1 ] || usage
    search_archive "$1"
    ;;
  *)
    usage
    ;;
esac
