#!/bin/bash
# Prints this run's mode, a tab, and why: "pr<TAB><origin>" or "local<TAB><the one step to PR mode>".
# UATU_MODE=local|pr overrides the pick; pr skips the checks, and a failing gh/glab call later drops to local.
# Usage: uatu-mode.sh [<uatu home>]

set -uo pipefail

dir=${1:-${UATU_HOME:-$HOME/.claude}}
local_mode() { printf 'local\t%s\n' "$1"; exit 0; }

case ${UATU_MODE:-auto} in
  local) local_mode "UATU_MODE=local is set — unset it to let uatu pick" ;;
  pr) printf 'pr\tUATU_MODE=pr\n'; exit 0 ;;
  auto) ;;
  *) local_mode "UATU_MODE=$UATU_MODE is not local, pr or auto" ;;
esac

git -C "$dir" rev-parse --git-dir > /dev/null 2>&1 || local_mode "make $dir a git repo: git -C $dir init"
origin=$(git -C "$dir" remote get-url origin 2>/dev/null) \
  || local_mode "add a GitHub or GitLab origin: git -C $dir remote add origin <url>"
host=$(sed -E 's#^([a-z+]+://)?([^@/]*@)?([^:/]+).*#\3#' <<< "$origin")
case $origin in
  *github*) cli=gh; labels_cmd=(gh label list --search uatu --json name --jq '.[].name'); create="gh label create uatu" ;;
  *gitlab*) cli=glab; labels_cmd=(glab label list --per-page 100 -F json --jq '.[].name'); create="glab label create --name uatu" ;;
  *) local_mode "origin $origin is not on GitHub or GitLab" ;;
esac
command -v "$cli" > /dev/null || local_mode "install $cli, then: $cli auth login"
"$cli" auth status --hostname "$host" > /dev/null 2>&1 || local_mode "sign in to $cli: $cli auth login"
err=$(mktemp)
trap 'rm -f "$err"' EXIT
labels=$(cd "$dir" && "${labels_cmd[@]}" 2> "$err") \
  || local_mode "$cli label list failed: $(head -n 1 "$err")"
grep -qx uatu <<< "$labels" || local_mode "create the label: (cd $dir && $create)"
printf 'pr\t%s\n' "$origin"
