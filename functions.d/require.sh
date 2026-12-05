# Check that every given command is available (binary, builtin, function or alias).
# Prints the missing ones on stderr and returns 1 if any is missing.
#.
# Usage: require CMD [CMD...] || return
# Example: require kubectl yq || return
# The subshell body keeps the loop variables out of the caller's shell.
require() (
    missing=''
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || missing="$missing $cmd"
    done
    if [ -n "$missing" ]; then
        echo "Error: missing required command(s):$missing" >&2
        exit 1
    fi
)
