POCKET="${POCKET:-$HOME/pocket}"

# Load all aliases, functions and exports (including untracked no_git/ ones)
_pocket_load() {
  # zsh aborts on unmatched globs by default; localoptions restores the setting on return
  if [ -n "${ZSH_VERSION:-}" ]; then setopt localoptions nullglob; fi
  for _pocket_f in "$POCKET"/*.d/*.sh "$POCKET"/*.d/no_git/*.sh; do
    # shellcheck source=/dev/null
    if [ -r "$_pocket_f" ]; then . "$_pocket_f"; fi
  done
  unset _pocket_f
}
_pocket_load
unset -f _pocket_load
