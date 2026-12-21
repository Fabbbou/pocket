# Print every pocket directory in POCKET_PATH, one per line, in load order.
# POCKET_PATH is colon-separated and defaults to POCKET alone.
# Usage: pocket_paths
pocket_paths() (
  rest="${POCKET_PATH:-$POCKET}:"
  while [ -n "$rest" ]; do
    dir="${rest%%:*}"
    rest="${rest#*:}"
    if [ -n "$dir" ]; then printf '%s\n' "$dir"; fi
  done
)
# Print the documentation comments and source path for each matching function.
# Usage: pocket_doc_function FUNCTION_NAME
# Searches functions.d in every pocket of POCKET_PATH, including no_git directories.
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

  # The awk program prints the file and the comment block above each match.
  # SC2016: $0 is awk's, not the shell's.
  # shellcheck disable=SC2016
  awk_doc='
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
  '
  documentation=$(pocket_paths | while IFS= read -r dir; do
    if [ -d "$dir/functions.d" ]; then
      find "$dir/functions.d" -type f -name '*.sh' -exec awk -v name="$1" "$awk_doc" {} + || exit 1
    fi
  done) || exit 1

  if [ -z "$documentation" ]; then
    printf 'Function not found: %s\n' "$1" >&2
    exit 1
  fi
  printf '%s\n' "$documentation"
)
# Report where pocket is installed, whether every file it loads is valid POSIX
# sh, and whether the origin repository of each pocket is private.
#.
# The POSIX checks are the ones CI runs: ShellCheck, then `dash -n` on each
# file, then a real `dash` load of load.sh that must print nothing on stderr.
# Run it before pushing a new alias or function. shellcheck and dash are each
# optional: a missing tool is reported and its check is skipped rather than
# failing, so the exit status still means something on a machine without them.
#.
# Every pocket in POCKET_PATH is checked. Exits 1 when a check fails, when a
# pocket is missing, and when a pocket's origin is PUBLIC: every file outside
# no_git/ is committed, so it would be published. Visibility is read with the
# GitHub CLI and reported as unknown when gh is unavailable.
# Usage: pocket_doctor
pocket_doctor() (
  rc=0
  skipped=0

  printf 'POCKET      %s\n' "${POCKET:-<unset>}"
  pockets=$(pocket_paths)
  if [ "$pockets" != "$POCKET" ]; then
    printf 'POCKET_PATH %s\n' "${POCKET_PATH}"
  fi

  if [ ! -d "$POCKET" ]; then
    printf 'POCKET      directory does not exist\n' >&2
    exit 1
  fi

  # Split lists on newlines only, with globbing off, so that odd characters
  # in a path cannot turn into extra words or match other files.
  oldifs=$IFS
  IFS='
'
  set -f

  # Everything load.sh would source, plus load.sh itself.
  files=''
  if [ -r "$POCKET/load.sh" ]; then
    files="$POCKET/load.sh"
  fi
  for dir in $pockets; do
    if [ ! -d "$dir" ]; then
      printf 'pocket      %s does not exist\n' "$dir" >&2
      rc=1
      continue
    fi
    found=$(find "$dir" -type f -name '*.sh' -path '*.d/*' 2>/dev/null | sort)
    if [ -n "$found" ]; then
      files="$files
$found"
    fi
  done
  printf 'files       %s shell file(s) to check\n' "$(printf '%s\n' "$files" | grep -c .)"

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
    load_path="${POCKET_PATH:-$POCKET}"
    # SC2016: $POCKET must expand inside the child dash, not here. It reaches
    # it through the assignments at the front of the same command.
    # shellcheck disable=SC2016
    load_err=$(POCKET="$POCKET" POCKET_PATH="$load_path" dash -c '. "$POCKET/load.sh"' 2>&1 >/dev/null)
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

  if [ "$skipped" -gt 0 ]; then
    printf 'note        %s check(s) skipped; CI runs all of them on push\n' "$skipped"
  fi

  for dir in $pockets; do
    if [ ! -d "$dir" ]; then continue; fi
    printf '\npocket      %s\n' "$dir"

    if [ ! -d "$dir/.git" ]; then
      printf 'git         not a git repository\n'
      continue
    fi

    origin=$(git -C "$dir" remote get-url origin 2>/dev/null) || origin=''
    printf 'origin      %s\n' "${origin:-<none>}"

    private_count=$(find "$dir" -path '*/no_git/*' -type f ! -name '.gitkeep' 2>/dev/null | wc -l | tr -d ' ')
    printf 'no_git      %s file(s), never committed\n' "$private_count"

    if [ -z "$origin" ]; then
      printf 'visibility  no origin remote: nothing is pushed anywhere yet\n'
      continue
    fi

    if ! command -v gh >/dev/null 2>&1; then
      printf 'visibility  unknown (gh not installed): check it on your forge\n'
      continue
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
        rc=1
        ;;
      *)
        printf 'visibility  unknown (could not read %s): check it manually\n' "$origin"
        ;;
    esac
  done

  set +f
  IFS=$oldifs
  exit "$rc"
)
