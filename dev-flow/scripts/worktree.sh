#!/usr/bin/env bash
#
# dev-flow worktree 工具 —— git worktree 并行开发封装
#
# 目的：让多个 feature 各自在独立的 git worktree（独立分支 + 独立工作目录）里开发，
#       互不干扰、可同时跑测试。约定：
#         分支名        dev-flow/<NNN-feature-name>
#         worktree 路径 <repo 同级>/<repo>.worktrees/<NNN-feature-name>
#
# CLI 用法（skill 文档默认用法）：
#   bash worktree.sh check                          # 环境自检；stdout 每行 key=value
#   bash worktree.sh next-nnn                       # 并行安全地算下一个 NNN
#   bash worktree.sh path <NNN-feature-name>        # 只计算 worktree 应在的绝对路径（不创建）
#   bash worktree.sh create <NNN-feature-name> [base]  # 建分支 + worktree；stdout 只输出绝对路径
#   bash worktree.sh list                           # 列出所有 dev-flow worktree
#   bash worktree.sh remove <NNN-feature-name> [--delete-branch]  # 移除 worktree（可选删分支）
#
# 失败约定：往 stderr 写一行原因，返回非零。
# stdout 契约：check / next-nnn / path / create 的 stdout 只放可被 $() 捕获的机器值，
#             人类可读信息一律走 stderr —— 保证 WT=$(worktree.sh create ...) 拿到纯路径。

set -uo pipefail

SPECS_DIR="${SPECS_DIR:-.claude/specs}"

repo_toplevel() { git rev-parse --show-toplevel 2>/dev/null; }

worktrees_root() {
  local top="$1" parent base
  parent=$(dirname "$top")
  base=$(basename "$top")
  echo "$parent/$base.worktrees"
}

branch_of() { echo "dev-flow/$1"; }

check() {
  local top
  top=$(repo_toplevel)
  if [ -z "$top" ]; then
    echo "git=no"
    echo "in_worktree=no"
    echo "⚠️ 当前不在 git 仓库内 —— worktree 并行开发不可用，只能在当前工作区顺序开发。" >&2
    return 0
  fi
  echo "git=yes"
  echo "toplevel=$top"
  echo "worktrees_root=$(worktrees_root "$top")"
  if [ -f "$top/.git" ]; then
    echo "in_worktree=yes"
    echo "⚠️ 当前已在一个 linked worktree 内。不建议在 worktree 里再套 worktree —— 请回主仓库再开新并行 feature。" >&2
  else
    echo "in_worktree=no"
  fi
  if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
    echo "dirty=yes"
  else
    echo "dirty=no"
  fi
}

next_nnn() {
  local max=0 n d b
  for d in "$SPECS_DIR"/*/ "$SPECS_DIR"/.archive/*/; do
    [ -d "$d" ] || continue
    n=$(basename "$d" | grep -oE '^[0-9]+' || true)
    [ -n "$n" ] || continue
    n=$((10#$n))
    [ "$n" -gt "$max" ] && max=$n
  done
  if repo_toplevel >/dev/null; then
    while IFS= read -r b; do
      n=$(echo "$b" | grep -oE 'dev-flow/[0-9]+' | grep -oE '[0-9]+' || true)
      [ -n "$n" ] || continue
      n=$((10#$n))
      [ "$n" -gt "$max" ] && max=$n
    done < <(git branch -a --format='%(refname:short)' 2>/dev/null | grep 'dev-flow/' || true)
  fi
  printf "%03d\n" $((max + 1))
}

worktree_path() {
  local name="$1" top
  top=$(repo_toplevel) || { echo "❌ 不在 git 仓库内" >&2; return 1; }
  echo "$(worktrees_root "$top")/$name"
}

create() {
  local name="$1" base="${2:-HEAD}" top branch wt root
  top=$(repo_toplevel) || { echo "❌ 不在 git 仓库内，无法创建 worktree" >&2; return 1; }
  branch=$(branch_of "$name")
  root=$(worktrees_root "$top")
  wt="$root/$name"
  if git show-ref --verify --quiet "refs/heads/$branch"; then
    echo "❌ 分支已存在：${branch}。清理：bash worktree.sh remove ${name} --delete-branch" >&2
    return 1
  fi
  if [ -e "$wt" ]; then
    echo "❌ 目标目录已存在：$wt" >&2
    return 1
  fi
  mkdir -p "$root" || { echo "❌ 无法创建 worktrees 根目录：$root" >&2; return 1; }
  if ! git worktree add -b "$branch" "$wt" "$base" >&2; then
    echo "❌ git worktree add 失败" >&2
    return 1
  fi
  echo "✅ worktree 就绪：${wt}（分支 ${branch}，基于 ${base}）" >&2
  echo "$wt"
}

list() {
  repo_toplevel >/dev/null || { echo "❌ 不在 git 仓库内" >&2; return 1; }
  local found=0 line wtpath branch
  wtpath=""
  while IFS= read -r line; do
    case "$line" in
      worktree\ *) wtpath="${line#worktree }" ;;
      branch\ *)
        branch="${line#branch refs/heads/}"
        case "$branch" in
          dev-flow/*)
            found=1
            printf "%-50s %s\n" "$branch" "$wtpath"
            ;;
        esac
        ;;
    esac
  done < <(git worktree list --porcelain 2>/dev/null)
  [ "$found" -eq 1 ] || echo "（没有 dev-flow/* worktree）"
}

remove() {
  local name="$1"; shift || true
  local del_branch=0
  [ "${1:-}" = "--delete-branch" ] && del_branch=1
  local top branch wt
  top=$(repo_toplevel) || { echo "❌ 不在 git 仓库内" >&2; return 1; }
  branch=$(branch_of "$name")
  wt="$(worktrees_root "$top")/$name"
  if [ -d "$wt" ]; then
    git worktree remove "$wt" 2>/dev/null \
      || git worktree remove --force "$wt" 2>/dev/null \
      || { echo "⚠️ git worktree remove 失败（可能有未提交改动）。确认后重试：git worktree remove --force $wt" >&2; return 1; }
    echo "✅ 已移除 worktree：$wt" >&2
  else
    echo "⚠️ worktree 目录不存在（可能已清理）：$wt" >&2
    git worktree prune 2>/dev/null
  fi
  if [ "$del_branch" -eq 1 ]; then
    if git show-ref --verify --quiet "refs/heads/$branch"; then
      git branch -D "$branch" >&2 && echo "✅ 已删分支：$branch" >&2
    fi
  else
    echo "ℹ️ 分支 $branch 保留（PR 合并后可 git branch -d $branch 清理）" >&2
  fi
}

usage() {
  cat >&2 <<'EOF'
用法：
  bash worktree.sh check
  bash worktree.sh next-nnn
  bash worktree.sh path   <NNN-feature-name>
  bash worktree.sh create <NNN-feature-name> [base-branch]
  bash worktree.sh list
  bash worktree.sh remove <NNN-feature-name> [--delete-branch]
EOF
  exit 2
}

[ $# -ge 1 ] || usage
cmd="$1"; shift

case "$cmd" in
  check)      check ;;
  next-nnn)   next_nnn ;;
  path)       [ $# -ge 1 ] || usage; worktree_path "$1" ;;
  create)     [ $# -ge 1 ] || usage; create "$1" "${2:-HEAD}" ;;
  list)       list ;;
  remove)     [ $# -ge 1 ] || usage; remove "$@" ;;
  *)          usage ;;
esac
