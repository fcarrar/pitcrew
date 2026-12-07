#!/bin/bash
# install.sh: link pitcrew's skills into ~/.claude/skills/ and its scripts into ~/.local/bin/.
# Run it from inside a clone. It never touches your project repos, and never overwrites a file
# that isn't already a link into this clone.
# Env: CLAUDE_CONFIG_DIR (~/.claude) for a second account; PITCREW_BIN (~/.local/bin).
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
BIN="${PITCREW_BIN:-$HOME/.local/bin}"
mkdir -p "$SKILLS" "$BIN"

link() {   # link <source> <target>
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    echo "skip  $2 (exists and is not a link)"; return
  fi
  if [ -L "$2" ]; then
    case "$(readlink "$2")" in
      "$HERE"/*) ;;
      *) echo "skip  $2 (link points outside this clone)"; return ;;
    esac
  fi
  ln -sfn "$1" "$2" && echo "link  $2 -> $1"
}

for d in "$HERE"/skills/*/; do
  name=$(basename "$d")
  link "${d%/}" "$SKILLS/$name"
done
for s in heavy-run pr-gate; do
  link "$HERE/bin/$s" "$BIN/$s"
done

case ":$PATH:" in *":$BIN:"*) ;; *) echo "note: add $BIN to your PATH" ;; esac
echo "done. Copy the templates you need from $HERE/templates/ (see README)."
