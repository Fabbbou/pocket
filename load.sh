POCKET="${POCKET:-$HOME/pocket}"
POCKET_PATH="${POCKET_PATH:-$POCKET}"

# Load the aliases, functions and exports of every pocket in POCKET_PATH, left
# to right, so on a clash the last pocket wins (no_git/ ones after the others)
_pocket_load() {
  # zsh aborts on unmatched globs by default; localoptions restores the setting on return
  if [ -n "${ZSH_VERSION:-}" ]; then setopt localoptions nullglob; fi
  _pocket_rest="$POCKET_PATH:"
  while [ -n "$_pocket_rest" ]; do
    _pocket_dir="${_pocket_rest%%:*}"
    _pocket_rest="${_pocket_rest#*:}"
    if [ -z "$_pocket_dir" ]; then continue; fi
    for _pocket_f in "$_pocket_dir"/*.d/*.sh "$_pocket_dir"/*.d/no_git/*.sh; do
      # shellcheck source=/dev/null
      if [ -r "$_pocket_f" ]; then . "$_pocket_f"; fi
    done
  done
  unset _pocket_f _pocket_dir _pocket_rest
}
_pocket_load
unset -f _pocket_load
