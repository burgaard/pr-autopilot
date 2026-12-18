#!/usr/bin/env bash
# Checks the references that hold the instruction file and the topic files together. Nothing imports
# them, so a rename leaves one dangling and nothing fails: the next session is routed to a file that
# no longer exists, or re-derives a rule that was already written down. Pure text.
#
# Run from anywhere in the repo. Untracked files count, so it checks a draft before it is committed.
# Settings, by environment variable:
#   TOPIC_DIR         the topic files' directory (default docs/architecture)
#   INSTRUCTION_FILE  the file holding the Topic Map (default CLAUDE.md)
#   CHECK_FILES       more markdown files whose backticked paths and line citations are checked, such
#                     as your own skills; space-separated
#   PATH_ROOTS        extra directories a backticked path may be relative to, space-separated
#   PATH_IGNORE       an extended regex of backticked paths that name files outside the repo
#   SIZE_BUDGET       the instruction file's budget in bytes; past it, the check fails
#   TRIGGER_MAX_LINES when set, a Topic Map trigger naming a directory or a file longer than this
#                     fails unless scoped: "`file.go` (what part)" or "`sym` in `file.go`"
set -uo pipefail
export LC_ALL=C
root=$(git rev-parse --show-toplevel) || exit 2
cd "$root" || exit 2

topic_dir=${TOPIC_DIR:-docs/architecture}
instructions=${INSTRUCTION_FILE:-CLAUDE.md}
roots=". ${PATH_ROOTS:-}"
[ -f "$instructions" ] || { echo "no $instructions: set INSTRUCTION_FILE" >&2; exit 2; }
fail=0
report() { # <lines>: print them and fail when there are any
  [ -n "$1" ] || return 0
  printf '%s\n' "$1"
  fail=1
}

files() { git ls-files --cached --others --exclude-standard -- "$@" | sort -u; }

# Topic files are the .md files in TOPIC_DIR; those directly in it each need a Topic Map entry.
mapped_files= topic_files=
if [ -d "$topic_dir" ]; then
  topic_files=$(files "$topic_dir/*.md")
  mapped_files=$(printf '%s\n' "$topic_files" | grep -v "^$topic_dir/.*/" || true)
fi
rule_files=$(printf '%s ' "$instructions" $topic_files ${CHECK_FILES:-})

unfenced() { # a markdown file without its fenced code blocks, which quote rather than state
  awk '/^[ \t]*(```|~~~)/ { fence = !fence; next } !fence' "$1"
}
slug() { # a heading as GitHub anchors it, well enough for ordinary headings
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9 _-]//g' -e 's/ /-/g'
}

echo "1. relative markdown links and their anchors resolve"
# Every link in the rule files; elsewhere only links to a topic file or the instruction file, so a
# rename still fails on a README that points at it while an old changelog's links are not this check's.
links() {
  local f dir target path anchor h found own
  for f in $(files '*.md'); do
    [ -f "$f" ] || continue # deleted in the working tree
    dir=$(dirname "$f")
    case " $rule_files " in *" $f "*) own=1 ;; *) own=0 ;; esac
    unfenced "$f" | grep -o '](\([^)]*\))' | sed -e 's/^](//' -e 's/)$//' -e 's/ ".*"$//' |
      while IFS= read -r target; do
        case $target in http* | mailto:* | '') continue ;; esac
        if [ "$own" = 0 ]; then
          case $target in *"$(basename "$topic_dir")/"* | *"$(basename "$instructions")"*) ;; *) continue ;; esac
        fi
        path=${target%%#*}
        case $path in /*) path=${path#/}; dir=. ;; *) dir=$(dirname "$f") ;; esac # GitHub resolves /x from the root
        anchor=
        [ "$path" = "$target" ] || anchor=${target#*#}
        if [ -z "$path" ]; then
          path=$(basename "$f")
        elif [ ! -e "$dir/$path" ]; then
          printf '  BROKEN LINK    %s -> %s\n' "$f" "$target"
          continue
        fi
        [ -n "$anchor" ] && [ "${path##*.}" = md ] || continue
        found=0
        while IFS= read -r h; do
          [ "$(slug "${h#\#* }")" = "$anchor" ] && { found=1; break; }
        done < <(unfenced "$dir/$path" | grep '^#\{1,6\} ')
        [ "$found" = 1 ] || printf '  BROKEN ANCHOR  %s -> %s\n' "$f" "$target"
      done
  done
}
report "$(links)"

echo "2. the Topic Map has one entry per topic file, and each entry's file exists"
topic_map() {
  local f n p map
  map=$(unfenced "$instructions")
  for f in $mapped_files; do
    n=$(grep -c "^- \*\*\`$f\`\*\*" <<<"$map")
    [ "$n" -ge 1 ] || printf '  NO ENTRY       %s has no Topic Map entry in %s\n' "$f" "$instructions"
    [ "$n" -le 1 ] || printf '  DUPLICATE      %s has %s Topic Map entries\n' "$f" "$n"
  done
  grep -o "^- \*\*\`$topic_dir/[^\`]*\`\*\*" <<<"$map" | sed -e 's/^- \*\*`//' -e 's/`\*\*$//' |
    while IFS= read -r p; do
      [ -f "$p" ] || printf '  NO FILE        %s names %s\n' "$instructions" "$p"
    done
}
report "$(topic_map)"

echo "3. backticked file paths resolve"
# A path resolves from the repo root, from a PATH_ROOTS entry, or as the tail of a repo path: docs
# name a module's files relative to that module.
exts='py|pyi|md|mdx|rst|txt|sh|bash|ts|tsx|js|jsx|mjs|cjs|vue|svelte|go|rs|rb|java|kt|kts|swift|c|h|cc|cpp|hpp|cs|php|scala|ex|exs|erl|clj|lua|dart|sql|graphql|proto|json|jsonc|yaml|yml|toml|ini|cfg|conf|env|lock|xml|html|css|scss|less|tf|hcl|mk|gradle|csv'
known=$(files . | awk '{ print; while (sub(/\/[^\/]*$/, "")) print $0 "/" }' | sort -u)
paths() {
  local f p r found
  for f in $rule_files; do
    [ -f "$f" ] || continue
    unfenced "$f" | grep -o '`[^`]*`' | tr -d '`' | grep '/' | sed -e 's/[.,;)]*$//' | sort -u |
      while IFS= read -r p; do
        case $p in
          *'*'* | *'<'* | *'>'* | *'{'* | *' '* | *'|'* | *'$'* | *'~'* | /* | *://* | ../* | -*) continue ;;
        esac
        # A file has a source or config extension or a conventional bare name; a directory ends in a
        # slash. Not any extension: `services/indexer.sync` names a function, not a file.
        grep -qE "(\\.($exts)|/(Makefile|Dockerfile|Containerfile|Gemfile|Procfile|Justfile)|/)\$" <<<"$p" ||
          continue
        [ -z "${PATH_IGNORE:-}" ] || ! grep -qE "$PATH_IGNORE" <<<"$p" || continue
        found=0
        for r in $roots; do [ -e "$r/$p" ] && { found=1; break; }; done
        # A here-string, not a pipe: grep -q exits on the first match, and under pipefail the
        # writer's SIGPIPE would fail the test.
        [ "$found" = 1 ] ||
          ! grep -qE "(^|/)$(printf '%s' "$p" | sed 's/[.[\^$()+?{}|]/\\&/g')\$" <<<"$known" || found=1
        [ "$found" = 1 ] || printf '  MISSING        %s names %s\n' "$f" "$p"
      done
  done
}
report "$(paths)"

echo "4. no line-number citations"
# A line number is wrong within weeks; the symbol beside it survives the edit that moves it. URLs
# are blanked first, so a port or a GitHub link on the same line neither matches nor hides one.
line_refs() {
  local f
  for f in $rule_files; do
    [ -f "$f" ] || continue
    sed -E 's#https?://[^ )>`]*##g' "$f" |
      grep -nE '[A-Za-z0-9_/.-]+\.[A-Za-z]{1,6}(:[0-9]+|#L[0-9]+)|[A-Za-z0-9_-]\.[A-Za-z]{1,6},? lines? [0-9]+' |
      sed "s|^|  LINE NUMBER    $f:|"
  done
}
report "$(line_refs)"

echo "5. topic files describe the system as it is"
# A floor, not the rule: phrases that nearly always narrate a change. Bare "used to" also states a
# purpose ("the key used to sign"), so a reader catches the rest. Per paragraph, because a phrase can
# straddle a hard wrap.
history() {
  [ -n "$topic_files" ] || return 0
  # shellcheck disable=SC2086
  awk '
    BEGIN { RS = "" }
    {
      p = " " tolower($0) " "
      gsub(/[ \t\r\n]+/, " ", p)
      while (match(p, /[^a-z_]used to (be|have|write|call|return|run)[^a-z_]|[^a-z_](previously|formerly|originally)[^a-z_]|(before|since|shipped in) #[0-9]+/)) {
        from = RSTART > 30 ? RSTART - 30 : 1
        printf "  HISTORY        %s  \"...%s...\"\n", FILENAME, substr(p, from, RLENGTH + 60)
        p = substr(p, RSTART + RLENGTH)
      }
    }
  ' $topic_files
}
report "$(history)"

echo "6. the instruction file is within its budget"
size=$(wc -c <"$instructions" | tr -d ' ')
if [ -n "${SIZE_BUDGET:-}" ] && [ "$size" -gt "$SIZE_BUDGET" ]; then
  report "  OVER BUDGET    $instructions is $size bytes; its budget is $SIZE_BUDGET"
fi

if [ -n "${TRIGGER_MAX_LINES:-}" ]; then
  echo "7. Topic Map triggers are scoped"
  # A trigger naming a whole directory or a large file routes every change there to the topic, so
  # readers learn to skip it. Scoped means followed by "(…)" or preceded by "in"/"of" after symbols.
  triggers() {
    local p kind
    unfenced "$instructions" |
      awk '/^## Topic Map/ { on = 1; next } on && /^## / { on = 0 } on' |
      awk '/^- \*\*`/ { if (e != "") print e; e = $0; next } /^[ \t]/ && e != "" { e = e " " $0; next } { if (e != "") print e; e = "" } END { if (e != "") print e }' |
      while IFS= read -r entry; do
        rest=${entry#*\`\*\*}
        while [[ $rest =~ (^|[^\`]*)\`([^\`]+)\`(.*) ]]; do
          before=${BASH_REMATCH[1]} p=${BASH_REMATCH[2]} rest=${BASH_REMATCH[3]}
          kind=
          if [ -d "$p" ]; then kind=directory
          elif [ -f "$p" ] && [ "$(wc -l <"$p")" -gt "$TRIGGER_MAX_LINES" ]; then kind="file over $TRIGGER_MAX_LINES lines"
          fi
          [ -n "$kind" ] || continue
          [[ $rest =~ ^[[:space:]]*\( ]] && continue
          [[ $before =~ [[:space:]](in|of)[[:space:]]*$ ]] && continue
          printf '  BROAD TRIGGER  %s names %s (%s) without a scope\n' "$instructions" "$p" "$kind"
        done
      done
  }
  report "$(triggers)"
fi

if [ "$fail" -ne 0 ]; then
  echo "FAILED: see the lines above."
  exit 1
fi
echo "OK ($instructions: $size bytes)"
