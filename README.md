<p align="center">
  <img src="assets/logo.svg" alt="pocket logo" width="96">
</p>

<h1 align="center">pocket</h1>

<p align="center">
  <b>Your aliases and functions in a private repo, loading in any shell.</b><br>
  No tool to learn: just folders of POSIX <code>sh</code>, a tiny loader, and as many pockets as you need.
</p>

<p align="center">
  <a href="https://github.com/Fabbbou/pocket/actions/workflows/posix-check.yml"><img src="https://github.com/Fabbbou/pocket/actions/workflows/posix-check.yml/badge.svg" alt="posix-check"></a>
</p>

```sh
$ echo "alias gs='git status'" >> ~/pocket/aliases.d/git.sh
$ pocket_reload
$ gs
```

## Why pocket

- **Nothing to re-learn.** You touch your shell config twice a year. chezmoi, yadm and stow are
  powerful, but each comes with its own commands, templates or symlink model that you have to
  remember every time. Pocket has no CLI and no `apply` step. If you can write an alias, you
  already know how it works.
- **One set of files for every shell.** Everything is plain POSIX `sh`, so the same files load in
  bash, zsh, dash, ksh and busybox `ash`: your laptop, a server, a container. Frameworks like
  oh-my-zsh only cover one shell. CI catches a bashism when you commit, before it breaks a shell
  on another machine.
- **Private, with secrets kept out.** Your copy starts as a private repo (`pocket_doctor` checks
  it), and anything in `no_git/` is loaded but never committed. Sync, history and rollback are
  just git.
- **Use as many pockets as you need.** One private for you, one shared with your team, one per
  client or project: each is just a git repo with its own access rights. List them in
  `POCKET_PATH` and they load in order, yours last so it can override the rest.
- **You can find things again.** One file per topic instead of a `.bashrc` that only grows.

What it deliberately doesn't do: templating, per-machine variants, secret managers. If you need
those, chezmoi is the right tool.

## How it works

```
aliases.d/  functions.d/  exports.d/   ← one *.sh file per topic, committed
   └── no_git/                         ← same thing, gitignored (tokens, work stuff)
load.sh                                ← sources all of them, alphabetically
```

Your rc file gets one line, `. ~/pocket/load.sh`. No daemon, no symlinks, no generated files.

## Get started

**1.** [**Use this template**](https://github.com/Fabbbou/pocket/generate), name it, pick **Private**.

> **Don't fork.** GitHub won't let you make a fork of a public repo private, so your aliases
> would be public the moment you push. The template button creates a fresh repo you can mark
> Private.

**2.** Clone it and source it:

```sh
git clone https://github.com/<you>/<your-pocket>.git ~/pocket
echo '. "$HOME/pocket/load.sh"' >> ~/.zshrc    # or ~/.bashrc, ~/.kshrc…
exec $SHELL
```

**3.** Run `pocket_doctor`: it confirms your repo is private before you commit anything.

On another machine: clone, add the same line, done. Later, `git pull && pocket_reload` picks up
whatever you wrote elsewhere.

Installed somewhere other than `~/pocket`? `export POCKET=/your/path` before the `.` line.
Want the git aliases from `gitconfig` too? Run `pocket_setup_gitconfig`.

## As many pockets as you need

Keep your own pocket and add as many others as you like (one your team shares, one per client,
one for a side project) by listing them in `POCKET_PATH`, colon-separated, before the `.` line:

```sh
export POCKET_PATH="$HOME/team-pocket:$HOME/client-pocket:$HOME/pocket"
. "$HOME/pocket/load.sh"
```

- Pockets load **left to right**, so when two define the same alias the **last one wins**. That's
  the opposite of `PATH`: put yours last to override the others.
- `POCKET` is still your main pocket: the `pocket_*` commands live there and `pocket_cd` goes
  there. `pocket_reload`, `pocket_doctor` and the `pocket_list_*` commands cover every pocket.
- An extra pocket only needs the `*.d/` folders. If you make one from this template, delete its
  `aliases.d/pocket.sh` and `functions.d/pocket.sh`, so your main pocket's versions stay the
  only ones.
- Each pocket keeps its own `no_git/`, and `pocket_doctor` checks that every one of them is a
  private repo.
- Use `$HOME`, not `~`: a `~` inside quotes isn't expanded.

Without `POCKET_PATH`, only `POCKET` is loaded, as before.

## Commands

| Command | What it does |
|---|---|
| `pocket_reload` | Reload aliases, functions and exports from every pocket |
| `pocket_doctor` | Run the POSIX checks locally and confirm every pocket's repo is private (non-zero exit otherwise) |
| `pocket_list_aliases` / `_exports` / `_functions` | List what you have, by file (exports can show private values) |
| `pocket_doc_function NAME` | Show a function's file and the comment block above it |
| `pocket_paths` | Print every pocket in `POCKET_PATH`, in load order |
| `pocket_cd` / `pocket_vscode` | Jump into your main pocket / open it in VS Code |
| `pocket_setup_gitconfig` | Include `gitconfig` from your `~/.gitconfig` |

## Rules

- **POSIX only, on purpose.** The same files must load in whatever shell you're in: no `[[ ]]`, no
  arrays, no `${var//…}`, no `function` keyword, no `source` (use `.`). `local` is fine: dash,
  bash, zsh and busybox sh all support it. fish isn't POSIX and can't load these files.
- Only `*.sh` files are loaded, in alphabetical order within each pocket. If order matters, prefix the names
  (`10-base.sh`, `20-git.sh`).
- Files run in every new shell, so keep them fast and side-effect free. Single-quote aliases that
  contain `$(…)` or `$VAR`, or they run at load time instead of when you call them.

## CI and local checks

`.github/workflows/posix-check.yml` runs ShellCheck, `dash -n` on every file, then actually
sources `load.sh` in `dash` and fails on any stderr output. That last step matters: a bashism
like `[[` parses fine and only fails when it runs. A last step loads three pockets at once and checks that the
last one wins.

`pocket_doctor` runs the same three checks locally, then reports on each pocket:

```
$ pocket_doctor
POCKET      /home/you/pocket
files       8 shell file(s) to check
shellcheck  ok
dash -n     ok
dash load   ok

pocket      /home/you/pocket
origin      git@github.com:you/your-pocket.git
no_git      3 file(s), never committed
visibility  PRIVATE, safe to commit your aliases
```

`shellcheck` and `dash` are optional locally (a missing one is reported as skipped). Install them
with `apt install shellcheck dash` or `brew install shellcheck dash` for the same strictness as CI.

## Make it yours

It's a starting point, not a framework. Delete aliases you don't like (the git ones overlap with
oh-my-zsh's), rename or restructure the `*.d/` folders, drop `gitconfig`, or delete the CI
workflow if you don't care about POSIX. Only `load.sh` is load-bearing.

## Updating from upstream

```sh
git remote add upstream https://github.com/Fabbbou/pocket.git   # once
git fetch upstream
git merge upstream/main    # first time only: add --allow-unrelated-histories
```

Merge rather than `git pull`: with `pull.rebase=true`, a pull would replay your whole history onto
upstream's.

## License

MIT, see [LICENSE](LICENSE).
