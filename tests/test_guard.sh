#!/usr/bin/env bash
# Tests for hooks/guard.sh. Run: bash tests/test_guard.sh
# Uses a temporary fake home and project folder; touches nothing else.
set -u
TK="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/home/.claude" "$T/proj/drafts/x" "$T/proj/baseline"
echo '{}' > "$T/proj/project_settings.json"
ln -s "$TK" "$T/home/.claude/redcap-toolkit"
G="$T/home/.claude/redcap-toolkit/hooks/guard.sh"
pass=0; fail=0
check() {
  local name="$1" expect="$2" mode="$3" agent="$4" json="$5" proj="${6:-$T/proj}"
  printf '%s' "$json" | HOME="$T/home" CLAUDE_PROJECT_DIR="$proj" bash "$G" $mode $agent >/dev/null 2>&1
  local rc=$?
  if [ "$rc" = "$expect" ]; then pass=$((pass+1)); echo "PASS $name"; else fail=$((fail+1)); echo "FAIL $name (exit $rc, expected $expect)"; fi
}
S='$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts'
check "write in drafts allowed"            0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/x/spec.json\"}}"
check "write in baseline blocked"          2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/baseline/x.csv\"}}"
check "own memory allowed"                 0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/.claude/agent-memory/redcap-builder/MEMORY.md\"}}"
check "other agent's memory blocked"       2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/.claude/agent-memory/redcap-stylist/MEMORY.md\"}}"
check "dot-dot escape blocked"             2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/../baseline/x.csv\"}}"
check "data export write blocked"          2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/x/S_DATA_2026.csv\"}}"
check "metadata read allowed"              0 read  ""            "{\"tool_input\":{\"file_path\":\"$T/proj/baseline/S_DataDictionary_2026.csv\"}}"
check "data export read blocked"           2 read  ""            "{\"tool_input\":{\"file_path\":\"$T/proj/baseline/S_DATA_2026.csv\"}}"
check "reviewer memory read blocked"       2 read  no-memory     "{\"tool_input\":{\"file_path\":\"$T/proj/.claude/agent-memory/redcap-builder/MEMORY.md\"}}"
check "toolkit script allowed"             0 bash  ""            "{\"tool_input\":{\"command\":\"Rscript \\\"$S/validate.R\\\" --dict \\\"baseline/My File.csv\\\"\"}}"
check "tests allowed"                      0 bash  ""            "{\"tool_input\":{\"command\":\"Rscript ~/.claude/redcap-toolkit/tests/run_tests.R\"}}"
check "Rscript -e blocked"                 2 bash  ""            "{\"tool_input\":{\"command\":\"Rscript -e 'unlink(\\\"x\\\")'\"}}"
check "chained command blocked"            2 bash  ""            "{\"tool_input\":{\"command\":\"Rscript $S/validate.R --dict a.csv; rm -rf x\"}}"
check "other command blocked"              2 bash  ""            "{\"tool_input\":{\"command\":\"cat baseline/x.csv\"}}"
check "script outside toolkit blocked"     2 bash  ""            "{\"tool_input\":{\"command\":\"Rscript /tmp/validate.R\"}}"
check "data export argument blocked"       2 bash  ""            "{\"tool_input\":{\"command\":\"Rscript $S/validate.R --dict x_DATA_y.csv\"}}"
# workspace opened from a parent folder, symlinked paths, new change folders, mkdir
mkdir -p "$T/parent/study_redcap/drafts" "$T/parent/other/drafts"
echo '{}' > "$T/parent/study_redcap/project_settings.json"
ln -s "$T/proj" "$T/link"
check "workspace below the start folder allowed" 0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/parent/study_redcap/drafts/2026-12-12_x/spec.json\"}}" "$T/parent"
check "drafts without project_settings blocked"  2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/parent/other/drafts/x/spec.json\"}}" "$T/parent"
check "path through a symlink allowed"           0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/link/drafts/x/spec.json\"}}"
check "new change folder allowed"                0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/2026-12-12_new/sub/spec.json\"}}"
check "mkdir in drafts allowed"                  0 bash  ""            "{\"tool_input\":{\"command\":\"mkdir -p drafts/2026-12-12_x\"}}"
check "mkdir with spaces in drafts allowed"      0 bash  ""            "{\"tool_input\":{\"command\":\"mkdir -p \\\"$T/proj/drafts/a b\\\"\"}}"
check "mkdir in baseline blocked"                2 bash  ""            "{\"tool_input\":{\"command\":\"mkdir -p baseline/x\"}}"
check "mkdir chained blocked"                    2 bash  ""            "{\"tool_input\":{\"command\":\"mkdir -p drafts/x && rm -rf baseline\"}}"
check "own notes in a workspace below the start folder allowed" 0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/parent/study_redcap/.claude/agent-memory/redcap-builder/MEMORY.md\"}}" "$T/parent"
check "another agent's notes in that workspace blocked"         2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/parent/study_redcap/.claude/agent-memory/redcap-stylist/MEMORY.md\"}}" "$T/parent"
# notes are pinned to the workspace root (0.3.0)
mkdir -p "$T/proj/drafts/2026-12-12_x" "$T/proj2/drafts"
check "notes inside drafts/ blocked"                 2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/.claude/agent-memory/redcap-builder/MEMORY.md\"}}"
check "notes inside a change folder blocked"         2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/2026-12-12_x/.claude/agent-memory/redcap-builder/MEMORY.md\"}}"
check "notes inside history/ blocked"                2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/history/2026-12-12_x/.claude/agent-memory/redcap-builder/MEMORY.md\"}}"
check "other .claude files inside drafts/ blocked"   2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/x/.claude/settings.json\"}}"
check "workspace .claude/settings.json blocked"      2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/.claude/settings.json\"}}"
check "agent started in a change folder: notes there blocked" 2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/2026-12-12_x/.claude/agent-memory/redcap-builder/MEMORY.md\"}}" "$T/proj/drafts/2026-12-12_x"
check "agent started in a change folder: root notes allowed"  0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/.claude/agent-memory/redcap-builder/MEMORY.md\"}}" "$T/proj/drafts/2026-12-12_x"
check "agent started in a change folder: drafts allowed"      0 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/2026-12-12_x/spec.json\"}}" "$T/proj/drafts/2026-12-12_x"
check "agent started in a change folder: relative notes path blocked" 2 write redcap-builder "{\"tool_input\":{\"file_path\":\".claude/agent-memory/redcap-builder/MEMORY.md\"}}" "$T/proj/drafts/2026-12-12_x"
check "notes in a folder without project_settings blocked"    2 write redcap-builder "{\"tool_input\":{\"file_path\":\"$T/proj2/.claude/agent-memory/redcap-builder/MEMORY.md\"}}" "$T/proj2"
# read-only listing
check "ls allowed"                    0 bash "" "{\"tool_input\":{\"command\":\"ls drafts\"}}"
check "ls with options and a quoted path allowed" 0 bash "" "{\"tool_input\":{\"command\":\"ls -la \\\"drafts/a b\\\"\"}}"
check "pwd allowed"                   0 bash "" "{\"tool_input\":{\"command\":\"pwd\"}}"
check "ls piped blocked"              2 bash "" "{\"tool_input\":{\"command\":\"ls drafts | head\"}}"
check "ls chained blocked"            2 bash "" "{\"tool_input\":{\"command\":\"ls; rm -rf drafts\"}}"
check "ls of a data export blocked"   2 bash "" "{\"tool_input\":{\"command\":\"ls baseline/S_DATA_2026.csv\"}}"
check "ls with command substitution blocked" 2 bash "" "{\"tool_input\":{\"command\":\"ls \$(cat x)\"}}"
check "cat still blocked"             2 bash "" "{\"tool_input\":{\"command\":\"cat project_settings.json\"}}"

# read-only agents (reviewer, tester): no files written by scripts, no mkdir (0.4.0)
check "readonly: script without report allowed"  0 bash readonly "{\"tool_input\":{\"command\":\"Rscript \\\"$S/validate.R\\\" --dict a.csv --old b.csv\"}}"
check "readonly: --report blocked"               2 bash readonly "{\"tool_input\":{\"command\":\"Rscript \\\"$S/validate.R\\\" --dict a.csv --report drafts/x/r.md\"}}"
check "readonly: --out-dir blocked"              2 bash readonly "{\"tool_input\":{\"command\":\"Rscript $S/read_project_xml.R --xml a.xml --out-dir drafts/x\"}}"
check "readonly: --out blocked"                  2 bash readonly "{\"tool_input\":{\"command\":\"Rscript $S/build.R --spec s.json --out drafts/x/D.csv\"}}"
check "readonly: mkdir blocked"                  2 bash readonly "{\"tool_input\":{\"command\":\"mkdir -p $T/proj/drafts/y\"}}"
check "readonly: ls allowed"                     0 bash readonly "{\"tool_input\":{\"command\":\"ls drafts\"}}"
check "readonly: quoted --report blocked"        2 bash readonly "{\"tool_input\":{\"command\":\"Rscript $S/validate.R --dict a.csv \\\"--report\\\" drafts/x/r.md\"}}"
check "readonly: escaped --report blocked"       2 bash readonly "{\"tool_input\":{\"command\":\"Rscript $S/validate.R --dict a.csv --re\\\\port drafts/x/r.md\"}}"
check "builder: --report allowed"                0 bash ""       "{\"tool_input\":{\"command\":\"Rscript \\\"$S/validate.R\\\" --dict a.csv --report drafts/x/r.md\"}}"
check "readonly: --old (not --out) allowed"      0 bash readonly "{\"tool_input\":{\"command\":\"Rscript $S/diff.R --old a.csv --new b.csv\"}}"

# The hook commands in the agent files must block (exit 2) when the toolkit
# folder is missing or replaced, and run the guard when it is there.
hook_cmds() {
  grep -h 'command: "' "$TK"/agents/*.md | sed -e 's/^[[:space:]]*command: "//' -e 's/"$//' -e 's/\\"/"/g'
}
n_cmd=0
while IFS= read -r cmd; do
  n_cmd=$((n_cmd+1))
  printf '{}' | HOME="$T/nohome" sh -c "$cmd" >/dev/null 2>&1
  rc=$?
  if [ "$rc" = 2 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL hook command $n_cmd ran without the toolkit (exit $rc)"; fi
done <<EOF2
$(hook_cmds)
EOF2
echo "PASS all $n_cmd agent hook commands block when the toolkit is missing (unless a FAIL is listed above)"
mkdir -p "$T/fake/.claude/redcap-toolkit/hooks"
echo "other-toolkit" > "$T/fake/.claude/redcap-toolkit/toolkit.id"
printf '#!/bin/sh\nexit 0\n' > "$T/fake/.claude/redcap-toolkit/hooks/guard.sh"
first="$(hook_cmds | head -n 1)"
printf '{}' | HOME="$T/fake" sh -c "$first" >/dev/null 2>&1
check_rc=$?
if [ "$check_rc" = 2 ]; then pass=$((pass+1)); echo "PASS hook blocks when ~/.claude/redcap-toolkit is another toolkit"; else fail=$((fail+1)); echo "FAIL hook ran another toolkit's guard (exit $check_rc)"; fi
write_cmd="$(hook_cmds | grep 'write redcap-builder' | head -n 1)"
printf '%s' "{\"tool_input\":{\"file_path\":\"$T/proj/drafts/x/a.json\"}}" | HOME="$T/home" CLAUDE_PROJECT_DIR="$T/proj" sh -c "$write_cmd" >/dev/null 2>&1
rc=$?
if [ "$rc" = 0 ]; then pass=$((pass+1)); echo "PASS builder hook allows drafts/ when the toolkit is installed"; else fail=$((fail+1)); echo "FAIL builder hook with toolkit installed (exit $rc)"; fi
printf '%s' "{\"tool_input\":{\"file_path\":\"$T/proj/baseline/x.csv\"}}" | HOME="$T/home" CLAUDE_PROJECT_DIR="$T/proj" sh -c "$write_cmd" >/dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then pass=$((pass+1)); echo "PASS builder hook blocks baseline/ when the toolkit is installed"; else fail=$((fail+1)); echo "FAIL builder hook let a baseline/ write through (exit $rc)"; fi

echo "GUARD TESTS: passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
