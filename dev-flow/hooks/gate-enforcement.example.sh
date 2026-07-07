#!/usr/bin/env bash
#
# dev-flow 闸门 + TDD 硬强制 hook（示例 / 可选）
#
# 安装：
#   1. 把本文件复制到 `.claude/hooks/gate-enforcement.sh`（注意去掉 .example）
#   2. 在 `.claude/settings.json` 或 `~/.claude/settings.json` 配置：
#      {
#        "hooks": {
#          "PreToolUse": [
#            {
#              "matcher": "Bash",
#              "hooks": [{"type": "command", "command": "bash .claude/hooks/gate-enforcement.sh"}]
#            }
#          ]
#        }
#      }
#   3. chmod +x .claude/hooks/gate-enforcement.sh
#
# 行为：
#   A. 阻止违反闸门状态的 git commit / push 操作
#   B. 阻止违反 TDD 顺序的 git commit（feat/fix commit 必须有同 task 的前置 test commit）
#
# 输入：Claude Code 通过 stdin 传入 JSON，含 tool_input.command
# 退出码：0 = 放行；非零 = 阻止
#
# 应急绕过（不推荐）：环境变量 `DEV_FLOW_BYPASS=1` 跳过所有检查
#   例：DEV_FLOW_BYPASS=1 git commit -m "..."

set -euo pipefail

# 应急绕过
if [ "${DEV_FLOW_BYPASS:-}" = "1" ]; then
  exit 0
fi

# =============================================================
# 共用：读输入 + 过滤 git commit/push
# =============================================================

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')

if ! echo "$COMMAND" | grep -qE '^\s*git\s+(commit|push)\b'; then
  exit 0
fi

SPECS_DIR=".claude/specs"
if [ ! -d "$SPECS_DIR" ]; then
  exit 0  # 没用 dev-flow，放行
fi

# =============================================================
# 加载 commit.sh（暴露格式解析）—— 三级路径查找
# =============================================================
#
# 找不到 → stderr 打警告但放行，避免 silent failure（用户每次 commit 都能看到提醒）

COMMIT_LIB=""
for candidate in \
  "$SPECS_DIR/../skills/dev-flow/scripts/commit.sh" \
  "./.claude/skills/dev-flow/scripts/commit.sh" \
  "${CLAUDE_HOME:-}/skills/dev-flow/scripts/commit.sh" \
  "$HOME/.claude/skills/dev-flow/scripts/commit.sh"
do
  # CLAUDE_HOME 未设时第三项展开成 /skills/... 不会存在，跳过即可
  if [ -n "$candidate" ] && [ -f "$candidate" ]; then
    COMMIT_LIB="$candidate"
    break
  fi
done

if [ -z "$COMMIT_LIB" ]; then
  echo "⚠️ dev-flow hook: 找不到 commit.sh（项目级 / \$CLAUDE_HOME / 用户级 都没有），闸门 + TDD 检查未启用" >&2
  echo "   查找路径优先级：" >&2
  echo "     1. ./.claude/skills/dev-flow/scripts/commit.sh" >&2
  echo "     2. \$CLAUDE_HOME/skills/dev-flow/scripts/commit.sh" >&2
  echo "     3. ~/.claude/skills/dev-flow/scripts/commit.sh" >&2
  exit 0
fi
# shellcheck disable=SC1090
source "$COMMIT_LIB"

# =============================================================
# 决定本次操作针对哪个 feature（FEATURE_DIR）
# =============================================================
#
# 优先级：
#   1. git commit -m "<type>(NNN): T<X> ..." → 解析 NNN，用 NNN 对应目录（最权威）
#   2. 否则（push、chore、解析不到）→ 读 .claude/specs/CURRENT
#   3. 都没有 → 放行（没用 dev-flow 流水线在做这次操作）
#
# 注意：旧实现用 `ls -t` 取最新目录，会被无关 mtime 变动（git checkout / cat 旧 plan.md）
# 污染，导致拿错 feature → 闸门检查错乱。改用 NNN 后这种 silent mis-routing 消除。

FEATURE_NAME=""

# 1) 尝试从 git commit message 拿 NNN
if echo "$COMMAND" | grep -qE '^\s*git\s+commit\b' \
   && ! echo "$COMMAND" | grep -qE '\s--amend\b'; then
  COMMIT_MSG=$(echo "$COMMAND" | sed -nE 's/.*-m[[:space:]]+["\x27]([^"\x27]*)["\x27].*/\1/p')
  if [ -n "$COMMIT_MSG" ] && parse_commit_msg "$COMMIT_MSG"; then
    # CC_NNN 来自 commit.sh 解析结果
    # 用 NNN 反查目录（前缀匹配，因为目录是 NNN-feature-name 格式）
    FEATURE_NAME=$(find "$SPECS_DIR" -maxdepth 1 -type d -name "${CC_NNN}-*" \
                    -exec basename {} \; 2>/dev/null | head -1 || true)
  fi
fi

# 2) 回退到 CURRENT 指针
if [ -z "$FEATURE_NAME" ] && [ -f "$SPECS_DIR/CURRENT" ]; then
  FEATURE_NAME=$(head -1 "$SPECS_DIR/CURRENT" | tr -d '[:space:]')
fi

# 3) 仍找不到 → 放行
if [ -z "$FEATURE_NAME" ] || [ ! -d "$SPECS_DIR/$FEATURE_NAME" ]; then
  exit 0
fi

FEATURE_DIR="$SPECS_DIR/$FEATURE_NAME"
STATE_DIR="$FEATURE_DIR/.state"

# =============================================================
# A. 闸门状态检查
# =============================================================

check_gate() {
  local gate_num="$1"
  local product_file="$2"

  if [ -f "$FEATURE_DIR/$product_file" ] && [ ! -f "$STATE_DIR/gate-${gate_num}-approved" ]; then
    echo "❌ dev-flow gate enforcement: $product_file 存在但闸门 ${gate_num} 未通过" >&2
    echo "   feature: $FEATURE_NAME" >&2
    echo "   缺失文件: $STATE_DIR/gate-${gate_num}-approved" >&2
    echo "" >&2
    echo "   走完闸门 ${gate_num} 用户确认流程，dev-flow 会自动写状态文件后再 commit。" >&2
    echo "   要强行 commit，先 touch $STATE_DIR/gate-${gate_num}-approved（不推荐）。" >&2
    return 1
  fi
  return 0
}

check_gate 1 "spec.md" || exit 1
check_gate 2 "plan.md" || exit 1
if echo "$COMMAND" | grep -qE '^\s*git\s+push\b'; then
  check_gate 3 "verify.md" || exit 1
fi

# =============================================================
# B. TDD 顺序检查（仅 git commit -m，跳过 push / --amend / -F）
# =============================================================
#
# 规则：
#   - feat(NNN): T<X> ... 或 fix(NNN): T<X> ... 必须有前置的 test(NNN): T<X> commit
#   - refactor(NNN): T<X> ... 必须有前置的 feat 或 fix commit
#   - test(NNN): T<X> ... 直接放行（这是 🔴 红阶段）
#   - 不符合格式 → 放行（exempt task 或 non-dev-flow commit）

if ! echo "$COMMAND" | grep -qE '^\s*git\s+commit\b'; then
  exit 0
fi
if echo "$COMMAND" | grep -qE '\s--amend\b'; then
  exit 0
fi

# 上面解析 FEATURE_NAME 时已经调过 parse_commit_msg；若那次没解析到 NNN，
# 这里也不会有 dev-flow 格式可校验。重新解析以拿到 CC_TYPE / CC_TID。
COMMIT_MSG=$(echo "$COMMAND" | sed -nE 's/.*-m[[:space:]]+["\x27]([^"\x27]*)["\x27].*/\1/p')
if [ -z "$COMMIT_MSG" ] || ! parse_commit_msg "$COMMIT_MSG"; then
  exit 0
fi

# test 类型 commit 直接放行
if [ "$CC_TYPE" = "test" ]; then
  exit 0
fi

# feat / fix → 必须有前置 test 同 task
# 注：grep 用 `> /dev/null` 而非 `-q`，避免 pipefail + grep -q 早退导致 git log 收 SIGPIPE
if [ "$CC_TYPE" = "feat" ] || [ "$CC_TYPE" = "fix" ]; then
  GIT_LOG_OUT=$(git log --all --oneline 2>/dev/null || true)
  if ! echo "$GIT_LOG_OUT" | grep -E "$(match_pattern test "$CC_NNN" "$CC_TID")" > /dev/null; then
    echo "❌ dev-flow TDD enforcement: 未找到 T${CC_TID} 的 test commit" >&2
    echo "   即将提交：${CC_TYPE}(${CC_NNN}): T${CC_TID} ..." >&2
    echo "   需要先有：test(${CC_NNN}): T${CC_TID} ..." >&2
    echo "" >&2
    echo "   修复方法：" >&2
    echo "     1. 先 git reset 撤回这次实现" >&2
    echo "     2. 写测试 → 跑测试命令确认 FAIL → 提交 test(${CC_NNN}): T${CC_TID} ..." >&2
    echo "     3. 再提交本实现 commit" >&2
    echo "" >&2
    echo "   如果 T${CC_TID} 在 tasks.md 标了 'tdd: exempt'，应该用 chore/refactor/docs 之类的 type，不要用 feat/fix。" >&2
    echo "   应急绕过（仅限 hotfix 等特殊场景）：DEV_FLOW_BYPASS=1 git commit ..." >&2
    exit 1
  fi
fi

# refactor → 必须有前置 feat 或 fix 同 task
if [ "$CC_TYPE" = "refactor" ]; then
  GIT_LOG_OUT=$(git log --all --oneline 2>/dev/null || true)
  if ! echo "$GIT_LOG_OUT" | grep -E "$(match_pattern 'feat|fix' "$CC_NNN" "$CC_TID")" > /dev/null; then
    echo "❌ dev-flow TDD enforcement: T${CC_TID} 还没到 🟢 绿，不能重构" >&2
    echo "   即将提交：refactor(${CC_NNN}): T${CC_TID} ..." >&2
    echo "   需要先有：feat(${CC_NNN}): T${CC_TID} ... 或 fix(${CC_NNN}): T${CC_TID} ..." >&2
    echo "" >&2
    echo "   TDD 流程：🔴 红 (test) → 🟢 绿 (feat/fix) → 🔵 重构 (refactor)" >&2
    exit 1
  fi
fi

exit 0
