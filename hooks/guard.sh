#!/usr/bin/env bash
# guard.sh - PreToolUse hook used by the redcap-* agents (see agents/*.md).
#
#   guard.sh write <agent-name>  Write/Edit/NotebookEdit: allow only the
#                                workspace's drafts/ folder and the agent's own
#                                notes, pinned to the workspace root:
#                                <workspace>/.claude/agent-memory/<agent>/
#                                (<workspace> = the folder with project_settings.json).
#                                Any other .claude folder is blocked, also inside drafts/.
#   guard.sh read [no-memory]    Read/Grep/Glob: block participant data exports
#                                (file names containing _DATA_); with no-memory,
#                                also block .claude/agent-memory/ (reviewer)
#   guard.sh bash [readonly]     Bash: allow only "Rscript <toolkit script> ...",
#                                "mkdir -p <folder inside drafts/>", and the
#                                read-only listing commands "ls [options] [paths]"
#                                and "pwd". With readonly (reviewer, tester): no
#                                mkdir, and no script options that write files
#                                (--report, --out, --out-dir).
#
# Exit 0 = no objection; exit 2 = block (the reason on stderr goes to Claude).
# Fails closed: if the input cannot be read, the action is blocked.

set -u
mode="${1:-}"
agent="${2:-}"
input="$(cat)"

TOOLKIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

deny() {
  printf 'Blocked by redcap-toolkit guard: %s\n' "$1" >&2
  exit 2
}

# Print the first JSON string value for a key. Uses jq when available;
# otherwise a small awk reader that understands JSON string escapes.
json_get() {
  local key="$1"
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "$input" | jq -r --arg k "$key" '(.tool_input[$k] // .[$k]) // empty | strings' 2>/dev/null
    return
  fi
  printf '%s' "$input" | awk -v key="$key" '
    { buf = buf $0 "\n" }
    END {
      pat = "\"" key "\"[ \t\r\n]*:[ \t\r\n]*\""
      if (match(buf, pat) == 0) exit 0
      i = RSTART + RLENGTH
      n = length(buf)
      out = ""
      while (i <= n) {
        c = substr(buf, i, 1)
        if (c == "\\") {
          d = substr(buf, i + 1, 1)
          if (d == "n") out = out "\n"
          else if (d == "t") out = out "\t"
          else if (d == "r") out = out "\r"
          else if (d == "u") { out = out "?"; i += 4 }
          else out = out d
          i += 2
          continue
        }
        if (c == "\"") break
        out = out c
        i++
      }
      printf "%s", out
    }'
}

# ---- path helpers -----------------------------------------------------------

# Real path of $1: resolves symlinks in the deepest folder that exists and
# re-attaches the part that does not exist yet (new change folders, new files).
real_path() {
  local p="$1" tail=""
  while [ ! -d "$p" ]; do
    tail="/$(basename "$p")$tail"
    p="$(dirname "$p")"
    case "$p" in /|.|"") break ;; esac
  done
  printf '%s%s' "$(cd "$p" 2>/dev/null && pwd -P)" "$tail"
}

# macOS file systems are usually case-insensitive: compare lower-case there.
norm_case() {
  if [ "$(uname -s 2>/dev/null)" = "Darwin" ]; then
    printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
  else
    printf '%s' "$1"
  fi
}

project_dir() {
  local proj="${CLAUDE_PROJECT_DIR:-}"
  [ -n "$proj" ] || proj="$(json_get cwd)"
  proj="${proj//\\//}"
  printf '%s' "${proj%/}"
}

# Decide whether $1 (a path) may be written by agent $2.
# Allowed:
#   <workspace>/drafts/...                          (<workspace> holds project_settings.json,
#   <project>/drafts/...                             or is the folder Claude Code started in)
#   <workspace>/.claude/agent-memory/<agent>/...    (own notes; workspace root only)
# Blocked: every other path, including any other .claude folder (for example
# drafts/.claude/ or a change folder's .claude/, where notes would be lost).
# Prints the reason when it says no.
WHY=""
write_allowed() {
  local fp="$1" ag="$2" proj
  proj="$(project_dir)"
  fp="${fp//\\//}"
  case "$fp" in
    /*|[A-Za-z]:/*) ;;
    *) [ -n "$proj" ] || { WHY="relative path and no project folder"; return 1; }
       fp="$proj/$fp" ;;
  esac
  case "$fp" in
    */../*|*/..|*/./*) WHY="paths containing .. or . segments are not allowed"; return 1 ;;
    *_DATA_*) WHY="file names containing _DATA_ are participant data exports"; return 1 ;;
  esac
  local rfp lfp root
  rfp="$(real_path "$fp")"
  lfp="$(norm_case "$rfp")"
  # split the real path into folders
  local prefix="" part rest="${rfp#/}" IFS_SAVE="$IFS" seen_dh=""
  IFS='/'
  set -f
  set -- $rest
  set +f
  IFS="$IFS_SAVE"
  case "/$lfp/" in
    */.claude/*)
      # notes: <workspace>/.claude/agent-memory/<agent>/<file>, nothing else
      while [ "$#" -gt 0 ]; do
        part="$1"; shift
        if [ "$(norm_case "$part")" = ".claude" ]; then
          if [ -n "$ag" ] && [ "$#" -ge 3 ] &&
             [ "$(norm_case "$1")" = "agent-memory" ] && [ "$(norm_case "$2")" = "$(norm_case "$ag")" ] &&
             [ -f "$prefix/project_settings.json" ] && [ -z "$seen_dh" ]; then
            return 0
          fi
          break
        fi
        case "$(norm_case "$part")" in drafts|history) seen_dh=1 ;; esac
        prefix="$prefix/$part"
      done
      WHY="agent notes belong only in <workspace>/.claude/agent-memory/${ag:-<agent>}/, where <workspace> is the folder that holds project_settings.json (not drafts/, history/ or a change folder); other .claude folders are blocked. Real path tried: $rfp"
      return 1
      ;;
  esac
  if [ -n "$proj" ]; then
    root="$(norm_case "$(real_path "$proj")")"
    case "$lfp" in
      "$root/drafts/"*) return 0 ;;
    esac
  fi
  # workspace marker: .../<workspace>/drafts/... with <workspace>/project_settings.json
  while [ "$#" -gt 1 ]; do
    part="$1"; shift
    if [ "$(norm_case "$part")" = "drafts" ]; then
      if [ -f "$prefix/project_settings.json" ]; then return 0; fi
    fi
    prefix="$prefix/$part"
  done
  WHY="the path is not inside drafts/ of the project folder (${proj:-unknown}) or of a toolkit workspace (a folder with project_settings.json), and is not the agent's own notes folder <workspace>/.claude/agent-memory/${ag:-<agent>}/. Real path tried: $rfp"
  return 1
}

case "$mode" in

  write)
    [ -n "$agent" ] || deny "guard.sh write needs the agent name"
    fp="$(json_get file_path)"
    [ -n "$fp" ] || fp="$(json_get notebook_path)"
    [ -n "$fp" ] || deny "no file path in the request"
    write_allowed "$fp" "$agent" && exit 0
    deny "$agent may write only in drafts/ and in its own notes folder: $WHY. Start Claude Code in the workspace folder, or check that the workspace has project_settings.json."
    ;;

  read)
    # optional second argument "no-memory": also block other agents' memory notes
    for k in file_path path pattern glob; do
      v="$(json_get "$k")"
      case "$v" in
        *_DATA_*) deny "files with _DATA_ in the name are participant data exports; the toolkit works with metadata only" ;;
      esac
      if [ "$agent" = "no-memory" ]; then
        case "$v" in
          *agent-memory*) deny "the reviewer works independently and does not read agent memory folders" ;;
        esac
      fi
    done
    exit 0
    ;;

  bash)
    cmd="$(json_get command)"
    [ -n "$cmd" ] || deny "empty or unreadable command"
    nl=$'\n'
    case "$cmd" in
      *";"*|*"&"*|*"|"*|*">"*|*"<"*|*'`'*|*'$('*|*"$nl"*)
        deny "only one command at a time, without ; & | < > \` \$( or line breaks" ;;
      *_DATA_*)
        deny "files with _DATA_ in the name are participant data exports" ;;
    esac
    sq="'"
    readonly=""
    [ "${2:-}" = "readonly" ] && readonly=1
    # read-only listing: pwd, and ls with options and paths (names only)
    if [[ "$cmd" =~ ^pwd([[:space:]]+-[LP])?[[:space:]]*$ ]]; then exit 0; fi
    lsre="^ls([[:space:]]+-[A-Za-z1]+)*([[:space:]]+(\"[^\"]*\"|${sq}[^${sq}]*${sq}|[^[:space:]\"${sq}-][^[:space:]\"${sq}]*))*[[:space:]]*$"
    if [[ "$cmd" =~ $lsre ]]; then exit 0; fi
    mk="^mkdir[[:space:]]+-p[[:space:]]+(\"([^\"]+)\"|${sq}([^${sq}]+)${sq}|([^[:space:]\"${sq}]+))[[:space:]]*$"
    if [[ "$cmd" =~ $mk ]]; then
      [ -n "$readonly" ] && deny "this agent is read-only: no mkdir"
      target="${BASH_REMATCH[2]}${BASH_REMATCH[3]}${BASH_REMATCH[4]}"
      target="${target/#\~/$HOME}"
      write_allowed "$target/x" "" && exit 0
      deny "mkdir is allowed only inside drafts/: $WHY"
    fi
    re="^Rscript[[:space:]]+(--vanilla[[:space:]]+)?(\"([^\"]+)\"|${sq}([^${sq}]+)${sq}|([^[:space:]\"${sq}]+))([[:space:]].*)?$"
    [[ "$cmd" =~ $re ]] || deny "agents may run only: Rscript \"\$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/<script>.R\" ..., mkdir -p <folder in drafts/>, ls [options] [paths], or pwd. To look inside files use the Read tool; to find where a field or phrase is used, run find_refs.R."
    script="${BASH_REMATCH[3]}${BASH_REMATCH[4]}${BASH_REMATCH[5]}"
    script="${script/#\~/$HOME}"
    script="${script//\$\{HOME\}/$HOME}"
    script="${script//\$HOME/$HOME}"
    base="$(basename "$script")"
    [[ "$base" =~ ^[a-z_]+\.R$ ]] || deny "not a toolkit script: $base"
    dir="$(cd "$(dirname "$script")" 2>/dev/null && pwd -P)" || deny "script folder not found: $(dirname "$script")"
    alt="$(cd "$HOME/.claude/skills/redcap-guide/scripts" 2>/dev/null && pwd -P)" || alt=""
    case "$dir" in
      "$TOOLKIT/skills/redcap-guide/scripts"|"$TOOLKIT/tests") ;;
      *)
        if [ -z "$alt" ] || [ "$dir" != "$alt" ]; then
          deny "scripts must come from the toolkit ($TOOLKIT)"
        fi
        ;;
    esac
    [ -f "$dir/$base" ] || deny "script not found: $dir/$base"
    # checked last: a failed =~ match resets BASH_REMATCH, which the lines above use
    flat="${cmd//\"/}"; flat="${flat//\'/}"; flat="${flat//\\/}"   # quotes and backslashes removed
    if [ -n "$readonly" ] && [[ "$flat" =~ [[:space:]]--(report|out|out-dir)([[:space:]=]|$) ]]; then
      deny "this agent is read-only: run the script without --report, --out or --out-dir and put the results in your final message"
    fi
    exit 0
    ;;

  *)
    deny "unknown guard mode '$mode'"
    ;;
esac
