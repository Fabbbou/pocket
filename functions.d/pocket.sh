# Print the documentation comments and source path for each matching function.
# Usage: pocket_doc_function FUNCTION_NAME
# Searches shell files in functions.d, including no_git directories.
pocket_doc_function() (
  if [ "$#" -ne 1 ]; then
    printf 'Usage: pocket_doc_function FUNCTION_NAME\n' >&2
    exit 1
  fi

  case "$1" in
    ''|[0-9]*|*[!a-zA-Z0-9_]*)
      printf 'Invalid function name: %s\n' "$1" >&2
      exit 1
      ;;
  esac

  documentation=$(find "$POCKET/functions.d" -type f -name '*.sh' -exec awk -v name="$1" '
    FNR == 1 { doc = "" }
    /^[[:space:]]*#/ {
      line = $0
      sub(/^[[:space:]]*#[[:space:]]?/, "", line)
      doc = doc line "\n"
      next
    }
    $0 ~ ("^[[:space:]]*" name "[[:space:]]*\\(\\)[[:space:]]*[{(]") {
      print FILENAME
      if (doc != "") printf "%s", doc
      else print "No documentation available."
    }
    { doc = "" }
  ' {} +) || exit 1

  if [ -z "$documentation" ]; then
    printf 'Function not found: %s\n' "$1" >&2
    exit 1
  fi
  printf '%s\n' "$documentation"
)
# Report where pocket is installed, how many private files it holds, and whether
# its origin repository is private.
#.
# Exits 1 with a warning when origin is PUBLIC: every file outside no_git/ is
# committed, so it would be published. Visibility is read with the GitHub CLI
# and simply reported as unknown when gh is unavailable.
# Usage: pocket_doctor
pocket_doctor() (
  printf 'POCKET      %s\n' "${POCKET:-<unset>}"

  if [ ! -d "$POCKET/.git" ]; then
    printf 'git         not a git repository\n'
    exit 0
  fi

  origin=$(git -C "$POCKET" remote get-url origin 2>/dev/null) || origin=''
  printf 'origin      %s\n' "${origin:-<none>}"

  private_count=$(find "$POCKET" -path '*/no_git/*' -type f ! -name '.gitkeep' 2>/dev/null | wc -l | tr -d ' ')
  printf 'no_git      %s file(s), never committed\n' "$private_count"

  if [ -z "$origin" ]; then
    printf 'visibility  no origin remote: nothing is pushed anywhere yet\n'
    exit 0
  fi

  if ! command -v gh >/dev/null 2>&1; then
    printf 'visibility  unknown (gh not installed): check it on your forge\n'
    exit 0
  fi

  visibility=$(gh repo view "$origin" --json visibility --jq .visibility 2>/dev/null) || visibility=''
  case "$visibility" in
    PRIVATE|INTERNAL)
      printf 'visibility  %s, safe to commit your aliases\n' "$visibility"
      ;;
    PUBLIC)
      printf 'visibility  PUBLIC\n'
      printf '\n' >&2
      printf 'WARNING: %s is a PUBLIC repository.\n' "$origin" >&2
      printf 'Every file outside no_git/ is committed and will be published.\n' >&2
      printf 'Make the repository private, or move private lines into *.d/no_git/.\n' >&2
      printf '\n' >&2
      exit 1
      ;;
    *)
      printf 'visibility  unknown (could not read %s): check it manually\n' "$origin"
      ;;
  esac
)
