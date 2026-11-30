#!/usr/bin/env bash
# run-tests.sh - run the daaf-lite guard battery against guard.sh.
#
# Usage (from anywhere):   bash .claude/hooks/tests/run-tests.sh [path/to/guard.sh]
# Try another awk:         DAAF_LITE_GUARD_AWK=gawk bash .claude/hooks/tests/run-tests.sh
# On a Mac, test the system bash 3.2 explicitly:  /bin/bash .claude/hooks/tests/run-tests.sh
#
# Reads cases.tsv (rows whose shell column is "bash"), builds a small fixture folder in tests/fixture/,
# sends each case to the guard (guard.sh, which runs guard.awk next to it) as Claude Code would, and
# compares the decision with the expected one.
# Prints one line per failure and a TOTAL/PASS/FAIL line; exits 1 if any case fails. Writes nothing
# outside tests/fixture/, which it deletes at the end. Compatible with bash 3.2; needs only awk.

# @@ PREAMBLE
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd) || exit 1
guard=${1:-"$here/../guard.sh"}
cases="$here/cases.tsv"
fixture="$here/fixture"
runner_bash=${BASH:-bash}
if [ ! -f "$guard" ]; then echo "ERROR: guard not found at $guard" >&2; exit 1; fi
if [ ! -f "$cases" ]; then echo "ERROR: cases.tsv not found next to this script" >&2; exit 1; fi
command -v awk >/dev/null 2>&1 || { echo "ERROR: awk is required" >&2; exit 1; }

# @@ FIXTURE
cleanup() {
  if [ -n "${fixture:-}" ] && [ -d "$fixture" ]; then rm -rf "${fixture:?}"; fi
}
trap cleanup EXIT
cleanup
mkdir -p "$fixture/research/T/data/raw" "$fixture/research/T/inputs" \
  "$fixture/research/T/scripts/scratch/tmp" "$fixture/research/T/output/tables" \
  "$fixture/research/T/output/logs" "$fixture/research/T/data/processed" "$fixture/_daaf_lite_download" \
  "$fixture/research/E/data/raw" || exit 1
for f in research/T/data/raw/cases.csv research/T/inputs/memo.txt research/T/scripts/scratch/probe_a.R \
         research/T/scripts/scratch/tmp/x.txt research/T/output/tables/old.csv budget.xlsx report.docx \
         _daaf_lite_download/kit.zip; do
  printf 'x\n' > "$fixture/$f" || exit 1
done
fixture_abs=$(cd "$fixture" && pwd)

# @@ BUILD_INPUTS
# One awk pass turns each bash case into: id<TAB>expect<TAB>fixtures<TAB>mode<TAB>payload, where payload is
# the JSON to send (or, for @ cases, the raw command text).
# shellcheck disable=SC2016  # a literal awk program; nothing in it is meant to expand
json_escape_awk='
function esc(s,   i, c, o) {
  o = ""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (c == "\\") o = o "\\\\"
    else if (c == "\"") o = o "\\\""
    else if (c == "\n") o = o "\\n"
    else if (c == "\t") o = o "\\t"
    else if (c == "\r") o = o "\\r"
    else if (c == CTL1) o = o "\\u0001"
    else o = o c
  }
  return o
}
function mk(tool, cmd) {
  return "{\"session_id\":\"test\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"" tool "\",\"tool_input\":{\"command\":\"" esc(cmd) "\"},\"cwd\":\"" esc(CWD) "\"}"
}
BEGIN { FS = "\t"; CTL1 = sprintf("%c", 1) }
/^#/ || NF < 5 { next }
$2 != SHELLNAME { next }
{
  cmd = $5; gsub(/<NL>/, "\n", cmd); gsub(/<U0001>/, CTL1, cmd)
  mode = "json"; payload = ""
  if (substr(cmd, 1, 1) == "@") {
    tag = cmd; sub(/ .*/, "", tag)
    rest = cmd; if (index(rest, " ") > 0) sub(/^[^ ]* /, "", rest); else rest = ""
    if (tag == "@EMPTY") { mode = "raw"; payload = "" }
    else if (tag == "@NOTJSON") { mode = "raw"; payload = "not json" }
    else if (tag == "@NO_TOOL_INPUT") { mode = "raw"; payload = "{\"session_id\":\"test\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Bash\",\"cwd\":\"" esc(CWD) "\"}" }
    else if (tag == "@TOOL_READ") { mode = "raw"; payload = "{\"session_id\":\"test\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Read\",\"tool_input\":{\"file_path\":\"research/T/data/raw/cases.csv\"},\"cwd\":\"" esc(CWD) "\"}" }
    else if (tag == "@TOOL_POWERSHELL") { mode = "raw"; payload = mk("PowerShell", rest) }
    else if (tag == "@TOOL_BASH") { mode = "raw"; payload = mk("Bash", rest) }
    else if (tag == "@BADJSON") { mode = "raw"; payload = "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"sudo ls\"" }
    else if (tag == "@LONG") { mode = "raw"; pad = rest; while (length(pad) < 60000) pad = pad "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"; payload = mk("Bash", pad) }
    else if (tag == "@CRLF") { mode = "crlf"; payload = mk("Bash", rest) }
    else if (tag == "@BROKEN") { mode = "broken"; payload = mk("Bash", rest) }
    else if (tag == "@BROKEN_AWK") { mode = "broken_awk"; payload = mk("Bash", rest) }
    else { mode = "unknown"; payload = tag }
  } else payload = mk("Bash", cmd)
  printf "%s\t%s\t%s\t%s\t%s\n", $1, $3, $4, mode, payload
}'
inputs="$fixture/.inputs.tsv"
awk -v SHELLNAME=bash -v CWD="$fixture_abs" "$json_escape_awk" "$cases" > "$inputs" || exit 1

# A copy of the guard with Windows line endings, for the @CRLF case.
awk '{ printf "%s\r\n", $0 }' "$guard" > "$fixture/.guard_crlf.sh" || exit 1
guard_dir=$(dirname "$guard")
if [ -f "$guard_dir/protected-paths.txt" ]; then
  cp "$guard_dir/protected-paths.txt" "$fixture/protected-paths.txt"
fi

# Copies with a syntax error, for the fail-open cases: @BROKEN (guard.sh with one "; fi" removed) and
# @BROKEN_AWK (guard.awk with an unbalanced brace). Each copy is checked to be really broken first.
mkdir -p "$fixture/.broken" "$fixture/.broken_awk" || exit 1
awk '/guard\.sh: no opinion/ { sub(/; fi$/, "") } { print }' "$guard" > "$fixture/.broken/guard.sh" || exit 1
cp "$guard_dir/guard.awk" "$fixture/.broken/guard.awk" 2>/dev/null
broken_ok=1
if "$runner_bash" -n "$fixture/.broken/guard.sh" 2>/dev/null; then broken_ok=0; fi
cp "$guard" "$fixture/.broken_awk/guard.sh" || exit 1
{ cat "$guard_dir/guard.awk"; printf 'function daaf_broken( {\n'; } > "$fixture/.broken_awk/guard.awk" 2>/dev/null
broken_awk_ok=1
if "${DAAF_LITE_GUARD_AWK:-awk}" -f "$fixture/.broken_awk/guard.awk" < /dev/null > /dev/null 2>&1; then broken_awk_ok=0; fi

# @@ RUN
total=0; pass=0; fail=0
tab=$(printf '\t')
start_seconds=$SECONDS
while IFS= read -r line || [ -n "$line" ]; do
  id=${line%%"$tab"*}; rest=${line#*"$tab"}
  expect=${rest%%"$tab"*}; rest=${rest#*"$tab"}
  fix=${rest%%"$tab"*}; rest=${rest#*"$tab"}
  mode=${rest%%"$tab"*}; payload=${rest#*"$tab"}
  total=$((total + 1))

  made=""
  if [ "$fix" != "-" ]; then
    old_ifs=$IFS; IFS=,
    for f in $fix; do
      mkdir -p "$fixture/$(dirname "$f")" && printf 'x\n' > "$fixture/$f" && made="$made $f"
    done
    IFS=$old_ifs
  fi

  target=$guard
  if [ "$mode" = "crlf" ]; then target="$fixture/.guard_crlf.sh"; fi
  if [ "$mode" = "broken" ]; then target="$fixture/.broken/guard.sh"; fi
  if [ "$mode" = "broken_awk" ]; then target="$fixture/.broken_awk/guard.sh"; fi
  if [ "$mode" = "unknown" ]; then
    got="error"; out=""; err="unknown special case $payload"; rc=99
  elif [ "$mode" = "broken" ] && [ "$broken_ok" != 1 ]; then
    got="error"; out=""; err="the @BROKEN copy of guard.sh still parses; the test cannot run"; rc=99
  elif [ "$mode" = "broken_awk" ] && [ "$broken_awk_ok" != 1 ]; then
    got="error"; out=""; err="the @BROKEN_AWK copy of guard.awk still runs; the test cannot run"; rc=99
  else
    out=$(cd "$fixture_abs" && printf '%s' "$payload" | "$runner_bash" "$target" 2>"$fixture/.stderr")
    rc=$?
    err=$(cat "$fixture/.stderr")
    case "$rc:$out" in
      2:*) got="deny" ;;
      0:) got="none" ;;
      0:*'"permissionDecision":"ask"'*) got="ask" ;;
      0:*'"permissionDecision":"deny"'*) got="deny" ;;
      *) got="error" ;;
    esac
    # Messages must follow the kit wording.
    if [ "$got" = "deny" ] && [ "$rc" = "2" ]; then
      case $err in "daaf-lite blocked this"*) ;; *) got="deny-bad-message" ;; esac
    fi
    if [ "$got" = "ask" ]; then
      case $out in '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"daaf-lite: '*) ;; *) got="ask-bad-output" ;; esac
      # JSON forbids raw control characters; Claude Code would drop such an answer and show no prompt.
      case $out in *[[:cntrl:]]*) got="ask-bad-json" ;; esac
    fi
  fi

  if [ "$got" = "$expect" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'FAIL %s: expected %s, got %s (exit %s)\n' "$id" "$expect" "$got" "$rc"
    if [ -n "$out" ]; then printf '     stdout: %.300s\n' "$out"; fi
    if [ -n "$err" ]; then printf '     stderr: %.300s\n' "$err"; fi
  fi
  for f in $made; do rm -f "$fixture/$f"; done
done < "$inputs"
elapsed=$((SECONDS - start_seconds))

# @@ REPORT
printf 'TOTAL %s / PASS %s / FAIL %s  (bash %s, awk %s, about %s s for all cases)\n' \
  "$total" "$pass" "$fail" "${BASH_VERSION:-?}" "${DAAF_LITE_GUARD_AWK:-awk}" "$elapsed"
if [ "$fail" -gt 0 ]; then exit 1; fi
exit 0
