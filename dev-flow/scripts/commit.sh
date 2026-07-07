#!/usr/bin/env bash
#
# dev-flow commit 工具 —— 格式定义 + 解析函数 + CLI 入口
#
# 三种使用方式：
#
# 1) CLI（skills 文档默认用法）：
#      dev-flow-commit <type> <NNN> <TID> <title> [-- <git commit extra args>]
#    例：
#      dev-flow-commit test 005 T003 "添加用户导出接口"
#      dev-flow-commit feat 005 T003 "添加用户导出接口" -- --signoff
#    自动：
#      - 按 canonical 格式拼 message
#      - feat/fix/refactor 时本地校验 TDD 顺序（不依赖 hook）
#      - 调 git commit -m "<message>" "$@"
#
# 2) 仅打印格式（不提交）：
#      dev-flow-commit --print <type> <NNN> <TID> <title>
#
# 3) 被 hook source（共用解析）：
#      source path/to/commit.sh
#      parse_commit_msg "$msg"   # 设置 CC_TYPE / CC_NNN / CC_TID
#
# 应急绕过 TDD 顺序检查：DEV_FLOW_BYPASS=1
#
# ⚠️ 修改 commit message 格式只动这一处（FORMAT_TEMPLATE + parse_commit_msg）。
#    hook 和所有 SKILL.md 文档都通过本脚本间接依赖格式。

set -euo pipefail

# =============================================================
# 格式定义（CHANGE HERE ONLY）
# =============================================================
#
# 当前格式：<type>(<NNN>): T<X> <title>
# 例：     feat(005): T003 添加用户导出接口
#
# 若将来改为末尾编号格式（如 "<type>: <title> (NNN/T<X>)"），
# 同步改 format_commit_msg + parse_commit_msg 两个函数即可，
# 其它代码不需要动。

format_commit_msg() {
  # $1=type $2=NNN $3=TID $4=title
  printf '%s(%s): T%s %s' "$1" "$2" "$3" "$4"
}

# 解析 commit message，成功时设置全局：
#   CC_TYPE  = feat|fix|test|refactor|chore|docs|build|style|perf|...
#   CC_NNN   = feature 编号（不带前导零规范化，原样保留）
#   CC_TID   = task 编号（原样保留 T 后的数字）
# 失败（不符合 dev-flow 格式）→ 返回非零、不设置变量
parse_commit_msg() {
  local msg="$1"
  CC_TYPE=$(echo "$msg" | sed -nE 's/^([a-z]+)\(([0-9]+)\):[[:space:]]*T([0-9]+).*/\1/p')
  CC_NNN=$(echo "$msg"  | sed -nE 's/^([a-z]+)\(([0-9]+)\):[[:space:]]*T([0-9]+).*/\2/p')
  CC_TID=$(echo "$msg"  | sed -nE 's/^([a-z]+)\(([0-9]+)\):[[:space:]]*T([0-9]+).*/\3/p')
  [ -n "$CC_TYPE" ] && [ -n "$CC_NNN" ] && [ -n "$CC_TID" ]
}

# 构造一个 grep -E 模式，用来在 git log 里找指定 (type, NNN, TID) 的 commit
# $1=type-alternation（如 "test" 或 "feat|fix"） $2=NNN $3=TID
match_pattern() {
  printf '(%s)\\(%s\\):[[:space:]]*T%s\\b' "$1" "$2" "$3"
}

# =============================================================
# CLI（被 source 时跳过）
# =============================================================
# 检测是否被 source：BASH_SOURCE[0] != $0 → 是 source
if [ "${BASH_SOURCE[0]:-$0}" != "$0" ]; then
  return 0 2>/dev/null || true
fi

usage() {
  cat >&2 <<'EOF'
用法：
  dev-flow-commit <type> <NNN> <TID> <title> [-- <git commit extra args>]
  dev-flow-commit --print <type> <NNN> <TID> <title>

type:  test | feat | fix | refactor | chore | docs | build | style | perf
NNN:   feature 编号（3 位数字，如 005）
TID:   task 编号数字（不带 T 前缀，如 003）
title: 任务标题（中英文均可，含空格请加引号）

例：
  dev-flow-commit test 005 003 "添加用户导出接口"
  → git commit -m "test(005): T003 添加用户导出接口"

应急绕过 TDD 顺序：DEV_FLOW_BYPASS=1 dev-flow-commit feat 005 003 "..."
EOF
  exit 2
}

PRINT_ONLY=0
if [ "${1:-}" = "--print" ]; then
  PRINT_ONLY=1
  shift
fi

[ $# -ge 4 ] || usage

CTYPE="$1"; CNNN="$2"; CTID="$3"; CTITLE="$4"
shift 4

# 收集 -- 之后的 git commit 透传参数
GIT_EXTRA=()
if [ "${1:-}" = "--" ]; then
  shift
  GIT_EXTRA=("$@")
fi

# 规范化 TID：允许用户写 T003 或 003，统一去掉前导 T
CTID="${CTID#T}"
CTID="${CTID#t}"

MSG=$(format_commit_msg "$CTYPE" "$CNNN" "$CTID" "$CTITLE")

if [ "$PRINT_ONLY" = "1" ]; then
  printf '%s\n' "$MSG"
  exit 0
fi

# ---- TDD 顺序本地校验（hook 是兜底）----
if [ "${DEV_FLOW_BYPASS:-}" != "1" ]; then
  GIT_LOG_OUT=$(git log --all --oneline 2>/dev/null || true)
  case "$CTYPE" in
    feat|fix)
      pat=$(match_pattern "test" "$CNNN" "$CTID")
      if ! echo "$GIT_LOG_OUT" | grep -E "$pat" > /dev/null; then
        echo "❌ dev-flow-commit: 未找到 T${CTID} 的 test commit" >&2
        echo "   即将提交：${MSG}" >&2
        echo "   需要先有：test(${CNNN}): T${CTID} ..." >&2
        echo "" >&2
        echo "   修复：先写测试 → dev-flow-commit test ${CNNN} ${CTID} \"<title>\"" >&2
        echo "   exempt task 应该用 chore/refactor/docs，不要用 feat/fix。" >&2
        echo "   应急绕过：DEV_FLOW_BYPASS=1 dev-flow-commit ..." >&2
        exit 1
      fi
      ;;
    refactor)
      pat=$(match_pattern "feat|fix" "$CNNN" "$CTID")
      if ! echo "$GIT_LOG_OUT" | grep -E "$pat" > /dev/null; then
        echo "❌ dev-flow-commit: T${CTID} 还没到 🟢 绿，不能重构" >&2
        echo "   即将提交：${MSG}" >&2
        echo "   需要先有：feat(${CNNN}): T${CTID} ... 或 fix(${CNNN}): T${CTID} ..." >&2
        echo "" >&2
        echo "   TDD 流程：🔴 红 (test) → 🟢 绿 (feat/fix) → 🔵 重构 (refactor)" >&2
        exit 1
      fi
      ;;
  esac
fi

# ---- 实际 commit ----
# 注：`"${GIT_EXTRA[@]}"` 在 set -u + 空数组下报 unbound（bash < 4.4）；用 +"$@" 形式规避
if [ ${#GIT_EXTRA[@]} -gt 0 ]; then
  exec git commit -m "$MSG" "${GIT_EXTRA[@]}"
else
  exec git commit -m "$MSG"
fi
