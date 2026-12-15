#!/usr/bin/env bash
# Install the REDCap toolkit into your personal Claude Code folder (~/.claude).
#
#   ./install.sh            link the toolkit (updates with `git pull`)
#   ./install.sh --copy     copy instead of linking (Windows, or if links fail)
#   ./install.sh --force    replace existing files with the same names (backs them up)
#   ./install.sh --uninstall
#
# What it does:
#   ~/.claude/redcap-toolkit        -> this folder (hooks and tests are used from here)
#   ~/.claude/agents/redcap-*.md    -> agents/
#   ~/.claude/skills/redcap-*/      -> skills/
# It does not change your Claude Code settings and installs no R packages.
#
# Link install (default): ~/.claude only holds links, so keep this folder where
# it is (not in Downloads). Moved it? Run ./install.sh again from the new place;
# old or broken links are replaced. Copy install (--copy): everything is copied
# into ~/.claude, so this folder can be deleted; update by running --copy again.

set -u
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
CLAUDE_DIR="${REDCAP_INSTALL_DIR:-$HOME/.claude}"   # REDCAP_INSTALL_DIR: for testing the installer only
MODE="link"
FORCE=0
UNINSTALL=0
for a in "$@"; do
  case "$a" in
    --copy) MODE="copy" ;;
    --force) FORCE=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "Unknown option: $a"; exit 1 ;;
  esac
done

# This installer only installs the REDCap toolkit. A copy of it inside another
# toolkit (e.g. one built from this one) must not touch the REDCap links.
if ! grep -qx "redcap-toolkit" "$REPO/toolkit.id" 2>/dev/null; then
  echo "This folder is not the REDCap toolkit (toolkit.id missing or different): $REPO"
  echo "Nothing was changed. If this is another toolkit built from this one, give it its own installer and names."
  exit 1
fi

# A link install keeps the files here. Temporary places break the install
# when they are cleaned up (e.g. ~/Downloads/redcap-toolkit 2).
if [ "$MODE" = "link" ] && [ "$UNINSTALL" = 0 ]; then
  case "$REPO/" in
    */Downloads/*|*/Desktop/*|/tmp/*|/private/tmp/*|/var/folders/*|*/.Trash/*)
      echo "Warning: the toolkit is in a temporary-looking place: $REPO"
      echo "  Links in ~/.claude will break when this folder is moved or cleaned up."
      echo "  Recommended: git clone <repo-url> ~/tools/redcap-toolkit, then run bash install.sh from there."
      echo "  (Or install with --copy.) Continuing."
      ;;
  esac
fi

if [ -n "${CLAUDE_CONFIG_DIR:-}" ] && [ "${CLAUDE_CONFIG_DIR%/}" != "$CLAUDE_DIR" ]; then
  echo "Note: CLAUDE_CONFIG_DIR is set to $CLAUDE_CONFIG_DIR. This installer uses $CLAUDE_DIR,"
  echo "and the agents' hooks expect the toolkit at \$HOME/.claude/redcap-toolkit."
fi

targets() {
  echo "$CLAUDE_DIR/redcap-toolkit|$REPO"
  for f in "$REPO"/agents/redcap-*.md; do
    echo "$CLAUDE_DIR/agents/$(basename "$f")|$f"
  done
  for d in "$REPO"/skills/redcap-*/; do
    d="${d%/}"
    echo "$CLAUDE_DIR/skills/$(basename "$d")|$d"
  done
}

# Toolkit root that a link target belongs to: the target itself for
# ~/.claude/redcap-toolkit, two levels up for agents/<file> and skills/<dir>.
link_root() {
  local t="$1" dest
  dest="$(readlink "$t")"
  case "$t" in
    "$CLAUDE_DIR/redcap-toolkit") printf '%s' "$dest" ;;
    *) printf '%s' "$(dirname "$(dirname "$dest")")" ;;
  esac
}

is_redcap_root() {
  # the REDCap toolkit: toolkit.id says so, or (older versions without
  # toolkit.id) its own guard and reviewer agent are there
  local r="$1"
  grep -qx "redcap-toolkit" "$r/toolkit.id" 2>/dev/null && return 0
  [ ! -e "$r/toolkit.id" ] && [ -f "$r/hooks/guard.sh" ] && [ -f "$r/agents/redcap-reviewer.md" ]
}

is_ours() {
  # a link into this folder; a link into another copy of the REDCap toolkit
  # (an earlier install from elsewhere); a broken link with one of our names
  # (the earlier folder was moved or deleted); or a copy carrying our marker
  local t="$1"
  if [ -L "$t" ]; then
    case "$(readlink "$t")" in "$REPO"*) return 0 ;; esac
    [ -e "$t" ] || return 0
    is_redcap_root "$(link_root "$t")"
    return
  fi
  [ -e "$t/.redcap-toolkit-copy" ] || grep -q "redcap-toolkit" "$t" 2>/dev/null
}

if [ "$UNINSTALL" -eq 1 ]; then
  targets | while IFS='|' read -r t src; do
    if [ -L "$t" ] || [ -e "$t" ]; then
      if is_ours "$t"; then rm -rf "$t" && echo "removed $t"; else echo "left $t (not installed by this toolkit)"; fi
    fi
  done
  exit 0
fi

mkdir -p "$CLAUDE_DIR/agents" "$CLAUDE_DIR/skills"
chmod +x "$REPO"/hooks/*.sh "$REPO"/install.sh "$REPO"/tests/*.sh 2>/dev/null

stamp="$(date +%Y%m%d-%H%M%S)"
problems=0
targets | while IFS='|' read -r t src; do
  if [ -L "$t" ] || [ -e "$t" ]; then
    if [ -L "$t" ] && [ "$(readlink "$t")" = "$src" ] && [ "$MODE" = "link" ]; then
      echo "ok      $t"
      continue
    fi
    if is_ours "$t" || [ "$FORCE" -eq 1 ]; then
      if ! is_ours "$t"; then mv "$t" "$t.bak-$stamp" && echo "backup  $t.bak-$stamp"; else rm -rf "$t"; fi
    else
      echo "SKIPPED $t already exists and was not installed by this toolkit (use --force to replace; a backup is kept)"
      continue
    fi
  fi
  if [ "$MODE" = "link" ]; then
    if ln -s "$src" "$t" 2>/dev/null; then echo "linked  $t"; else echo "FAILED  $t (could not create link; try --copy)"; fi
  else
    if [ "$t" = "$CLAUDE_DIR/redcap-toolkit" ]; then
      cp -R "$src" "$t" && touch "$t/.redcap-toolkit-copy" && echo "copied  $t"
    elif [ -d "$src" ]; then
      cp -R "$CLAUDE_DIR/redcap-toolkit/${src#$REPO/}" "$t" && touch "$t/.redcap-toolkit-copy" && echo "copied  $t"
    else
      cp "$CLAUDE_DIR/redcap-toolkit/${src#$REPO/}" "$t" && echo "copied  $t"
    fi
  fi
done

echo
if command -v Rscript >/dev/null 2>&1; then
  echo "R: $(Rscript --version 2>&1 | head -n 1)"
  if Rscript -e "q(status = if (requireNamespace('jsonlite', quietly = TRUE)) 0 else 1)" >/dev/null 2>&1; then
    echo "jsonlite: installed"
    echo "Run the script tests now:  Rscript \"$CLAUDE_DIR/redcap-toolkit/tests/run_tests.R\""
  else
    echo "jsonlite: NOT installed. In R: install.packages(\"jsonlite\")  (check your machine's install policy first)"
  fi
else
  echo "R: not found. The toolkit works without R, but script checks and the tester are skipped."
fi
command -v jq >/dev/null 2>&1 || echo "Note: jq not found; the hooks will use their built-in reader (fine)."
echo
echo "Next: start Claude Code in a project workspace folder, ask \"what agents are installed?\" (you should see five redcap-* agents),"
echo "type /redcap- to see the commands, then run /redcap-setup."
echo "Guard tests (optional): bash \"$CLAUDE_DIR/redcap-toolkit/tests/test_guard.sh\""
