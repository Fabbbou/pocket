alias pocket_cd='cd "$POCKET"'
alias pocket_vscode='code "$POCKET"'
alias pocket_reload='. "$POCKET/load.sh"'
# SC2154: 'first' and 'file' are assigned inside the subshell and by 'read'
# below, which ShellCheck cannot follow through an alias body.
# shellcheck disable=SC2154
alias pocket_list_aliases='find "$(cd "$POCKET/aliases.d" && pwd -P)" -type f -name "*.sh" | sort | (first=1; while IFS= read -r file; do if [ -n "$first" ]; then first=; else printf "\n"; fi; if [ -t 1 ]; then printf "\033[1;36m%s\033[0m\n" "$file"; else printf "%s\n" "$file"; fi; sed -n "s/^alias //p" "$file" | sort -u; done)'
# SC2154: 'first' and 'file' are assigned inside the subshell and by 'read'
# below, which ShellCheck cannot follow through an alias body.
# shellcheck disable=SC2154
alias pocket_list_exports='find "$(cd "$POCKET/exports.d" && pwd -P)" -type f -name "*.sh" | sort | (first=1; while IFS= read -r file; do if [ -n "$first" ]; then first=; else printf "\n"; fi; if [ -t 1 ]; then printf "\033[1;36m%s\033[0m\n" "$file"; else printf "%s\n" "$file"; fi; sed -n "s/^[[:space:]]*export[[:space:]]\{1,\}//p" "$file" | sort -u; done)'
alias pocket_list_functions='find "$POCKET/functions.d" -type f -name "*.sh" -exec sed -n "s/^[[:space:]]*\([a-zA-Z_][a-zA-Z0-9_]*\)[[:space:]]*()[[:space:]]*[{(].*/\1/p" {} + | sort -u'
alias pocket_setup_gitconfig='git config --global include.path "$POCKET/gitconfig"'