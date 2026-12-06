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
# Report where pocket is installed, whether every file it loads is valid POSIX
# sh, and whether its origin repository is private.
#.
# The POSIX checks are the ones CI runs: ShellCheck, then `dash -n` on each
# file, then a real `dash` load of load.sh that must print nothing on stderr.
# Run it before pushing a new alias or function. shellcheck and dash are each
# optional: a missing tool is reported and its check is skipped rather than
# failing, so the exit status still means something on a machine without them.
#.
# Exits 1 when a check fails, and when origin is PUBLIC: every file outside
# no_git/ is committed, so it would be published. Visibility is read with the
# GitHub CLI and reported as unknown when gh is unavailable.
# Usage: pocket_doctor
pocket_doctor() (
  rc=0
  skipped=0

  printf 'POCKET      %s\n' "${POCKET:-<unset>}"

  if [ ! -d "$POCKET" ]; then
    printf 'POCKET      directory does not exist\n' >&2
    exit 1
  fi

  # Everything load.sh would source, plus load.sh itself.
  files=$(find "$POCKET" -type f -name '*.sh' -path '*.d/*' 2>/dev/null | sort)
  if [ -r "$POCKET/load.sh" ]; then
    files="$POCKET/load.sh
$files"
  fi
  printf 'files       %s shell file(s) to check\n' "$(printf '%s\n' "$files" | grep -c .)"

  # Split the list on newlines only, with globbing off, so that odd characters
  # in a path cannot turn into extra words or match other files.
  oldifs=$IFS
  IFS='
'
  set -f

  if command -v shellcheck >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    if shellcheck --shell=sh $files; then
      printf 'shellcheck  ok\n'
    else
      printf 'shellcheck  FAILED, see above\n'
      rc=1
    fi
  else
    printf 'shellcheck  skipped, shellcheck is not installed\n'
    skipped=$((skipped + 1))
  fi

  if command -v dash >/dev/null 2>&1; then
    syntax_rc=0
    # shellcheck disable=SC2086
    for f in $files; do
      dash -n "$f" || syntax_rc=1
    done
    if [ "$syntax_rc" -eq 0 ]; then
      printf 'dash -n     ok\n'
    else
      printf 'dash -n     FAILED, see above\n'
      rc=1
    fi

    # Load it for real: a file can parse and still break a fresh shell.
    # SC2016: $POCKET must expand inside the child dash, not here. It reaches
    # it through the assignment at the front of the same command.
    # shellcheck disable=SC2016
    load_err=$(POCKET="$POCKET" dash -c '. "$POCKET/load.sh"' 2>&1 >/dev/null)
    load_rc=$?
    if [ "$load_rc" -ne 0 ]; then
      printf 'dash load   FAILED, load.sh exited %s\n' "$load_rc"
      rc=1
    elif [ -n "$load_err" ]; then
      printf 'dash load   FAILED, load.sh wrote to stderr\n'
      rc=1
    else
      printf 'dash load   ok\n'
    fi
    if [ -n "$load_err" ]; then
      printf '%s\n' "$load_err" >&2
    fi
  else
    printf 'dash -n     skipped, dash is not installed\n'
    printf 'dash load   skipped, dash is not installed\n'
    skipped=$((skipped + 2))
  fi

  set +f
  IFS=$oldifs

  if [ "$skipped" -gt 0 ]; then
    printf 'note        %s check(s) skipped; CI runs all of them on push\n' "$skipped"
  fi

  if [ ! -d "$POCKET/.git" ]; then
    printf 'git         not a git repository\n'
    exit "$rc"
  fi

  origin=$(git -C "$POCKET" remote get-url origin 2>/dev/null) || origin=''
  printf 'origin      %s\n' "${origin:-<none>}"

  private_count=$(find "$POCKET" -path '*/no_git/*' -type f ! -name '.gitkeep' 2>/dev/null | wc -l | tr -d ' ')
  printf 'no_git      %s file(s), never committed\n' "$private_count"

  if [ -z "$origin" ]; then
    printf 'visibility  no origin remote: nothing is pushed anywhere yet\n'
    exit "$rc"
  fi

  if ! command -v gh >/dev/null 2>&1; then
    printf 'visibility  unknown (gh not installed): check it on your forge\n'
    exit "$rc"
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

  exit "$rc"
)
