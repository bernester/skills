#!/usr/bin/env bash
# Regression test for uatu-digest.sh: the opt-in CLI update and dependency report, commands stubbed.
# Usage: tests/uatu-cli-update.sh [path-to-uatu-digest.sh]
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
digest=${1:-$root/plugins/uatu/skills/uatu/scripts/uatu-digest.sh}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_COMMON_DIR
unset UATU_HOME UATU_CACHE UATU_MODE UATU_UPDATE_CLI UATU_LESSONS UATU_PAPERCUTS CLAUDE_CODE_EXECPATH
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 STUB=$tmp

mkdir "$tmp/bin"
cat > "$tmp/bin/claude" <<'STUB'
#!/usr/bin/env bash
case $1 in
  --version) echo "$(cat "$STUB/version") (Claude Code)" ;;
  update)
    echo "claude $*" >> "$STUB/calls"
    [ -z "$(find "$HOME/.cache/uatu/digest.md" -mmin -30 2>/dev/null)" ] || echo 'digest fresh' >> "$STUB/calls"
    if [ -n "${STUB_UPDATE_FAILS:-}" ]; then
      printf 'Checking for updates\nError: connection refused at %s/.local\ntry again\n' "$HOME"
      exit 1
    fi
    echo 2.1.346 > "$STUB/version" ;;
esac
STUB
cat > "$tmp/bin/curl" <<'STUB'
#!/usr/bin/env bash
out= url=
while [ $# -gt 0 ]; do
  case $1 in -o) out=$2; shift ;; http*) url=$1 ;; esac
  shift
done
case ${STUB_CURL_FAILS:+x}$url in x*) exit 22 ;; */CHANGELOG.md) cp "$STUB/CHANGELOG.md" "$out" ;; *) exit 22 ;; esac
STUB
cat > "$tmp/bin/npx" <<'STUB'
#!/usr/bin/env bash
echo "npx $*" >> "$STUB/calls"
echo '[{"name":"old-skill","status":"outdated"},{"name":"new-skill","status":"up_to_date"}]'
exit 1
STUB
cat > "$tmp/bin/brew" <<'STUB'
#!/usr/bin/env bash
echo "brew $*" >> "$STUB/calls"
[ "$1" = list ] && { printf 'gh 1.0\njq 1.0\n'; exit 1; }
echo '{"formulae":[{"name":"gh"}],"casks":[]}'
exit 1
STUB
cp "$tmp/bin/claude" "$tmp/session-claude"
chmod +x "$tmp/bin/"* "$tmp/session-claude"
command -v jq | xargs -I{} ln -s {} "$tmp/bin/jq"
printf '# Changelog\n\n## 2.1.346\n- e346\n\n## 2.1.344\n- e344\n\n## 2.1.342\n- e342\n\n## 2.1.99\n- e99\n' > "$tmp/CHANGELOG.md"

fail=0
run() { # case, installed version, last run's version or empty, then VAR=value… -- digest args…
  local name=$1 version=$2 last=$3 env=()
  shift 3
  while [ "$1" != -- ]; do env+=("$1"); shift; done
  shift
  home=$tmp/$name
  mkdir -p "$home/.claude/uatu" "$home/.claude/projects" "$home/.agents"
  echo '{}' > "$home/.agents/.skill-lock.json"
  [ -z "$last" ] || printf 'schema\tdate\tcli\tissues_read\n4\t2026-01-01\t%s\t0\n' "$last" > "$home/.claude/uatu/history.tsv"
  mkdir -p "$home/.cache/uatu"
  echo 'last run' > "$home/.cache/uatu/digest.md"
  touch -t 202601010000 "$home/.cache/uatu/digest.md"
  echo "$version" > "$tmp/version"
  : > "$tmp/calls"
  env ${env[@]+"${env[@]}"} HOME="$home" PATH="$tmp/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    bash "$digest" ${1+"$@"} > /dev/null
  out=$(cat "$home/.cache/uatu/digest.md")
  calls=$(cat "$tmp/calls")
}
has() { # case, text, fixed string
  grep -qF -- "$3" <<<"$2" || { echo "FAIL $1: missing '$3'" >&2; fail=1; }
}
hasnt() {
  ! grep -qF -- "$3" <<<"$2" || { echo "FAIL $1: unexpected '$3'" >&2; fail=1; }
}

run on 2.1.342 2.1.342 UATU_UPDATE_CLI=1 CLAUDE_CODE_EXECPATH="$tmp/session-claude" --
has on "$calls" 'claude update'
has on "$calls" 'digest fresh'
has on "$out" 'CLI: `2.1.342` → `2.1.346`'
has on "$out" 'This session runs on `2.1.346`'
has on "$out" '**2 releases newer than `2.1.342`.**'
has on "$out" '- e344'
hasnt on "$out" '- e342'
hasnt on "$out" 'update failed'
hasnt on "$out" 'releases behind'
has on "$out" 'skill `old-skill` is outdated — `npx skills update -g old-skill`'
hasnt on "$out" 'new-skill'
has on "$out" 'tool `gh` is outdated — `brew upgrade gh`'
has on "$calls" 'brew outdated --json=v2 gh jq'
has on "$(tail -1 "$home/.claude/uatu/history.tsv")" $'\t2.1.346\t'

run failing 2.1.342 2.1.342 UATU_UPDATE_CLI=1 STUB_UPDATE_FAILS=1 --
has failing "$out" '**CLI update failed** (1: Error: connection refused at ~/.local)'
has failing "$out" 'CLI: `2.1.342` → `2.1.342`'
has failing "$out" '**2 releases newer than `2.1.342`.**'

run off 2.1.342 '' --
has off "$out" 'CLI: `2.1.342` · window'
has off "$out" 'The installed CLI `2.1.342` is 2 releases behind — `claude update`.'
hasnt off "$out" '## Dependencies'
[ -z "$calls" ] || { echo "FAIL off: called '$calls'" >&2; fail=1; }

run no-fetch 2.1.342 2.1.342 UATU_UPDATE_CLI=1 -- --no-fetch
hasnt no-fetch "$out" '## Dependencies'
[ -z "$calls" ] || { echo "FAIL no-fetch: called '$calls'" >&2; fail=1; }

# 2.1.343 is not in the changelog, and 2.1.99 sorts above it as text.
run skipped 2.1.346 2.1.343 --
has skipped "$out" '**2 releases newer than `2.1.343`.**'
has skipped "$out" '- e344'
hasnt skipped "$out" '- e342'
hasnt skipped "$out" '- e99'
hasnt skipped "$out" 'releases behind'

run unread 2.1.342 2.1.342 UATU_UPDATE_CLI=1 STUB_CURL_FAILS=1 --
has unread "$(tail -1 "$home/.claude/uatu/history.tsv")" $'\t2.1.342\t'

[ "$fail" -eq 0 ] || exit 1
echo "ok uatu cli update"
