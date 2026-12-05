# Squash the whole history of the current branch into a single commit.
# Extra args are passed to git commit-tree (e.g. -m "message").
# Usage: gsquash_all -m "Initial commit"
gsquash_all() {
  git reset "$(git commit-tree 'HEAD^{tree}' "$@")"
}
