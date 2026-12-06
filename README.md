<p align="center">
  <img src="assets/logo.svg" alt="pocket logo" width="96">
</p>

# pocket

**Your shell aliases and functions, organized.** One file per topic, in plain POSIX `sh`,
versioned in your own private repo and checked by CI.

[![posix-check](https://github.com/Fabbbou/pocket/actions/workflows/posix-check.yml/badge.svg)](https://github.com/Fabbbou/pocket/actions/workflows/posix-check.yml)

```sh
$ echo "alias gs='git status'" >> ~/pocket/aliases.d/git.sh
$ pocket_reload
$ gs
```

That's the whole thing. No DSL, no templating, no `apply` step — `load.sh` is fourteen lines.

## Less is more

Plenty of tools manage dotfiles properly — chezmoi, yadm, stow — with templating, secret backends
and per-machine variants. Pocket does none of that on purpose.

You touch a tool like this maybe twice a year. Anything you'd have to re-learn each time is a cost,
not a feature. So there is nothing to remember: your aliases are shell files in folders, and
`load.sh` sources them. If you can write an alias, you already know how pocket works.

## Why

- **Your shell startup file stops being a junk drawer.** Aliases in `aliases.d/`, functions in
  `functions.d/`, environment variables in `exports.d/` — one file per topic, so you can find
  what you wrote six months ago.
- **Private by default.** One click gives you your own private repo. Syncing, history and
  rollback are just git.
- **Secrets stay out of git.** Anything under `no_git/` is loaded normally and never committed.
- **Portable across shells.** Everything is plain POSIX `sh`, so one set of files loads in bash,
  zsh, dash, ksh and busybox `ash` — no per-shell variants to keep in sync. CI enforces it:
  ShellCheck plus a real `dash` load on every push, so a stray `[[ ]]` is caught at commit time
  instead of the next time you open a shell.

## Start

**1.** [**Use this template**](https://github.com/Fabbbou/pocket/generate) → name it → pick **Private**.

> **Don't fork.** On GitHub a fork of a public repo cannot be made private — it inherits the
> parent's visibility, so your aliases would be public the moment you push. The template button
> creates a fresh repo that you can mark Private.

**2.** Clone it and source it:

```sh
git clone https://github.com/<you>/<your-pocket>.git ~/pocket
echo '. "$HOME/pocket/load.sh"' >> ~/.zshrc    # or ~/.bashrc, ~/.kshrc… whichever yours reads
exec $SHELL
```

Installing somewhere other than `~/pocket`? `export POCKET=/your/path` before that `.` line.
Want the git aliases from `gitconfig` too? Run `pocket_setup_gitconfig`.

**3.** Run `pocket_doctor` — it confirms your repo is private before you commit anything.

On your next machine: clone, add the same rc line, done. `git pull && pocket_reload` picks up
whatever you wrote elsewhere.

## What goes where

| | Committed? | For |
|---|---|---|
| `*.d/*.sh` | yes, to **your private** repo | everything you want synced across machines |
| `*.d/no_git/` | **never** (gitignored) | tokens, credential helpers, anything that shouldn't be in git at all |

Both are loaded the same way.

## Layout

```
pocket/
├── aliases.d/          # aliases, one file per topic (base, git, python…)
│   └── no_git/         # private/work aliases, gitignored
├── functions.d/        # functions, one file per topic
│   └── no_git/         # private/work functions, gitignored
├── exports.d/          # environment variables
│   └── no_git/         # private/work exports, gitignored
├── gitconfig           # git aliases (include it from ~/.gitconfig)
├── load.sh             # sources everything above
├── LICENSE
└── .github/workflows/
    └── posix-check.yml # CI: ShellCheck + dash
```

`load.sh` sources every `*.sh` file in `*.d/` and then in `*.d/no_git/`, in alphabetical order. If
order matters, prefix the file names (`10-base.sh`, `20-git.sh`).

## Make it yours

A starting point, not a framework — it's your repo now.

- Delete any alias or function you don't like. The git ones overlap with oh-my-zsh's; drop them
  if you already have those.
- Don't care about POSIX? Delete `.github/workflows/posix-check.yml` and write whatever your own
  shell supports.
- Rename files, restructure the `*.d/` folders, throw out `gitconfig`. Nothing is load-bearing
  except `load.sh`.

## Commands

- `pocket_reload`: reload aliases, functions, and exports.
- `pocket_doctor`: run the POSIX checks locally, then report where pocket is installed, how many
  `no_git/` files it holds, and whether its origin repository is private. Exits non-zero if a check
  fails or the repository is public. Run it before you push.
- `pocket_cd`: cd into the pocket directory.
- `pocket_vscode`: open the pocket directory in VS Code.
- `pocket_list_aliases` / `pocket_list_exports` / `pocket_list_functions`: list what you have,
  grouped by source file. Listing exports can display private values.
- `pocket_doc_function NAME`: show a function's source path and documentation — the consecutive
  comment lines immediately before its declaration.
- `pocket_setup_gitconfig`: include `gitconfig` from your `~/.gitconfig`.

## Rules

- **POSIX only — that's the point.** The same files have to load in whatever shell you're sitting
  in, so the lowest common denominator wins: no `[[ ]]`, no arrays, no `${var//…}`, no `function`
  keyword, no `source` (use `.`). `local` is the one exception: dash, bash, zsh and busybox sh all
  support it. (`fish` is the one shell left out: it isn't POSIX and can't source `sh` files, so
  pocket's files won't load there — it would need a parallel set of `*.fish` files.)
- Only `*.sh` files are loaded.
- Keep files fast and side-effect free: they run in every new shell. Single-quote aliases that
  contain `$(…)` or `$VAR`, otherwise they run at load time instead of when you call them.

## CI

`.github/workflows/posix-check.yml` runs ShellCheck, then `dash -n` on every file, then sources
`load.sh` in `dash` for real and checks it prints nothing on stderr — the last one matters, because
a bashism like `[[` parses fine and only fails when it runs.

`pocket_doctor` runs those same three locally, so you can check a new function before pushing:

```
$ pocket_doctor
POCKET      /home/you/pocket
files       8 shell file(s) to check
shellcheck  ok
dash -n     ok
dash load   ok
origin      git@github.com:you/your-pocket.git
no_git      3 file(s), never committed
visibility  PRIVATE, safe to commit your aliases
```

`shellcheck` and `dash` are optional: a missing one is reported as skipped instead of failing, so
install them (`apt install shellcheck dash`, `brew install shellcheck dash`) if you want the local
check to be as strict as CI.

## Updating

```sh
git remote add upstream https://github.com/Fabbbou/pocket.git   # once
git fetch upstream
git merge upstream/main
```

A template copy starts with no shared history, so the **first** merge needs
`git merge upstream/main --allow-unrelated-histories`. Merge rather than `git pull`: if you have
`pull.rebase=true`, a pull would try to replay your whole history onto upstream's.

## License

MIT — see [LICENSE](LICENSE).
