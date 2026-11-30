#!/usr/bin/env bash
# If this file was saved with Windows line endings, stop now and let the command through (fail open).
IFS= read -r _daaf_first_line < "${BASH_SOURCE[0]:-$0}" 2>/dev/null; case "$_daaf_first_line" in *$'\r') exit 0 ;; esac #
# If an edit broke this file (bash cannot parse it), let the command through instead of blocking every command.
"${BASH:-bash}" -n "${BASH_SOURCE[0]:-$0}" 2>/dev/null || exit 0
#
# guard.sh - daaf-lite-starter-kit PreToolUse guard for Claude Code's Bash tool.
#
# Runs on macOS (bash 3.2, BSD awk) and in Git Bash on Windows. Needs only bash and awk; no jq.
# Claude Code starts it for every Bash tool call (see .claude/settings.json) and pipes the call as JSON
# on stdin. The guard reads the command and answers in one of three ways:
#   - no opinion: prints nothing, exits 0 (the permission mode decides, as if the guard were absent);
#   - ask:        prints one JSON object asking the user to confirm, exits 0;
#   - deny:       writes the reason for Claude to stderr, exits 2.
# It never allows anything. Any error, odd input or missing tool means "no opinion" (fail open).
# The checks themselves are the awk program in guard.awk, next to this file (awk -f guard.awk); this file
# runs it, does the file tests it asks for, and prints the decision. What each check does is described in
# .claude/hooks/README.md; the test battery is in tests/.
# Debugging: set DAAF_LITE_GUARD_DEBUG=1 to get one line on stderr describing the decision.
# Testing another awk: set DAAF_LITE_GUARD_AWK to its name or path (default: awk).

# @@ PREAMBLE
trap 'exit 0' ERR
set -f

# @@ MESSAGES
daaf_message() {
  case $1 in
    D1) printf '%s' "daaf-lite blocked this: it downloads code and runs it straight away, which this kit never allows. Do not look for another way to run it. Tell the user what you wanted to install and why, and suggest the official installer or IT." ;;
    D2) printf '%s' "daaf-lite blocked this: it runs hidden (encoded) code that nobody can review. Do not retry it another way. Write the command out in plain text, or save it as a script file, and explain it to the user." ;;
    D3) printf '%s' "daaf-lite blocked this: it asks for administrator rights, which this kit never uses. Do not retry it another way. Tell the user what change you think is needed so they can make it or ask IT." ;;
    A1) printf '%s' "daaf-lite: this deletes the folder $2 and everything in it, outside scripts/scratch/. There may be no undo. Choose Yes only if you asked for this; otherwise choose No and ask Claude why it wanted it gone." ;;
    A2) printf '%s' "daaf-lite: this would change, move or delete $2, which counts as an original (in data/raw/ or inputs/, or an existing workbook or document, even one a script made). Choose Yes only if you asked for this; otherwise choose No and ask Claude to write a new file under output/." ;;
    A3) printf '%s' "daaf-lite: this installs, updates or removes software ($2). That changes this computer and may need IT approval. Choose Yes only if you want this done now." ;;
    A4) printf '%s' "daaf-lite: this git command can throw away work or history ($2). Choose Yes only if you meant it; a safer route is to commit or copy the files first." ;;
  esac
}

# @@ DECIDE
# shellcheck disable=SC2088  # the tests match a literal ~ typed in the command
daaf_test_path() {
  # $1 mode: E exists, F existing file, D folder that holds the file $3, N folder that holds anything.
  # $2 path, $3 second path (mode D only).
  local p q
  p=${2//\\//}
  q=${3//\\//}
  case $p in "~/"*) p=$HOME/${p#"~/"} ;; "~") p=$HOME ;; esac
  case $q in "~/"*) q=$HOME/${q#"~/"} ;; esac
  case $1 in
    E) if [ -e "$p" ] || [ -L "$p" ]; then return 0; fi ;;
    F) if [ -e "$p" ] && [ ! -d "$p" ]; then return 0; fi ;;
    D) if [ -d "$p" ] && [ -e "$q" ]; then return 0; fi ;;
    N) if [ -d "$p" ] && [ -n "$(ls -A -- "$p" 2>/dev/null)" ]; then return 0; fi ;;
  esac
  return 1
}

daaf_main() {
  local awk_bin input src dir frags line out rest nl tab old_ifs
  local deny_id="" ask_id="" ask_detail="" cwd msg
  awk_bin=${DAAF_LITE_GUARD_AWK:-awk}
  command -v "$awk_bin" >/dev/null 2>&1 || return 0
  input=$(cat) || return 0
  [ -n "$input" ] || return 0

  # @@ CONFIG
  src=${BASH_SOURCE[0]:-$0}
  case $src in */*) dir=${src%/*} ;; *) dir=. ;; esac
  frags=""
  if [ -r "$dir/protected-paths.txt" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      line=${line%$'\r'}
      line=${line//\\//}
      case $line in ''|'#'*) continue ;; esac
      frags="$frags|$line"
    done < "$dir/protected-paths.txt"
  fi

  # The checks live in guard.awk; a missing, unreadable or broken guard.awk fails open here.
  [ -r "$dir/guard.awk" ] || return 0
  IFS= read -r line < "$dir/guard.awk" || return 0
  case $line in *$'\r') return 0 ;; esac
  out=$(printf '%s\n' "$input" | "$awk_bin" -v PFRAGS="$frags" -f "$dir/guard.awk" 2>/dev/null) || return 0
  [ -n "$out" ] || return 0

  nl='
'
  tab=$(printf '\t')
  old_ifs=$IFS
  rest=$out
  while [ -n "$rest" ]; do
    case $rest in
      *"$nl"*) line=${rest%%"$nl"*}; rest=${rest#*"$nl"} ;;
      *) line=$rest; rest="" ;;
    esac
    IFS=$tab
    # shellcheck disable=SC2086
    set -- $line
    IFS=$old_ifs
    case $1 in
      CWD)
        cwd=${2//\\//}
        if [ "$cwd" != "-" ] && [ -d "$cwd" ]; then cd "$cwd" 2>/dev/null || true; fi
        ;;
      DENY)
        if [ -z "$deny_id" ]; then deny_id=$2; fi
        ;;
      ASK)
        if [ -z "$ask_id" ]; then ask_id=$2; ask_detail=$3; fi
        ;;
      CHK)
        if [ -z "$ask_id" ] && daaf_test_path "$3" "$4" "$5"; then ask_id=$2; ask_detail=$6; fi
        ;;
    esac
  done

  if [ -n "$deny_id" ]; then
    msg=$(daaf_message "$deny_id")
    if [ "${DAAF_LITE_GUARD_DEBUG:-}" = "1" ]; then printf 'daaf-lite guard.sh: deny %s\n' "$deny_id" >&2; fi
    printf '%s\n' "$msg" >&2
    exit 2
  fi
  if [ -n "$ask_id" ]; then
    msg=$(daaf_message "$ask_id" "$ask_detail")
    if [ "${DAAF_LITE_GUARD_DEBUG:-}" = "1" ]; then printf 'daaf-lite guard.sh: ask %s\n' "$ask_id" >&2; fi
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$msg"
    exit 0
  fi
  if [ "${DAAF_LITE_GUARD_DEBUG:-}" = "1" ]; then printf 'daaf-lite guard.sh: no opinion\n' >&2; fi
  return 0
}

daaf_main "$@" || exit 0
exit 0
