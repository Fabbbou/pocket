alias g='git'
alias gpf='git push --force-with-lease'
alias gitalias='git config --get-regexp ^alias'
alias galias='git config --get-regexp ^alias'
alias gac='git add . && git commit -m'

alias gb="git for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads/ | head -n 10"
alias gball="git for-each-ref --sort=-committerdate --format='%(committerdate:relative) %(refname:short)' refs/heads/"
alias gc="git commit"
alias gca="git commit --amend"
alias gco="git checkout"
alias gl="git log -n 4 --pretty=oneline --abbrev-commit --abbrev=8"
alias gla="git log --pretty=oneline"
alias gp="git push -u origin HEAD"
alias gprev="git show --name-status HEAD"
alias gpt="git push -u origin HEAD --tags"
alias gr1="git reset --soft HEAD~1"
alias gs="git status"
alias gw="git worktree"

