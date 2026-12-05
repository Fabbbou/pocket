# pocket

**Your shell aliases and functions, organized.** One file per topic, in plain POSIX `sh`,
versioned in your own private repo and checked by CI.

[![posix-check](https://github.com/Fabbbou/pocket/actions/workflows/posix-check.yml/badge.svg)](https://github.com/Fabbbou/pocket/actions/workflows/posix-check.yml)

That's the whole workflow:

```sh
$ echo "alias gs='git status'" >> ~/pocket/aliases.d/git.sh
$ pocket_reload
$ gs
```

No scaffolding, no build step, no config format. A file, a line, a reload.

## Why

- **Nothing to learn.** To add an alias, open a file and write a line. No DSL, no templating,
  no `apply` step. `load.sh` is twelve lines — read it in twenty seconds.
- **Your `~/.bashrc` stops being a junk drawer.** Aliases live in `aliases.d/`, functions in
  `functions.d/`, environment variables in `exports.d/` — one file per topic (`git.sh`,
  `python.sh`, `docker.sh`), so you can actually find the thing you wrote six months ago.
- **Private by default.** One click gives you *your own private repo*. The aliases that name your
  employer's infrastructure stay yours.
- **Functions are documented and discoverable.** `pocket_list_functions` shows what you have;
  `pocket_doc_function NAME` prints its documentation and the file it came from.
- **CI keeps your files valid.** ShellCheck plus a real `dash` load on every push, so a stray
  bashism is caught at commit time instead of the next time you open a shell.
- **It's just git.** History, rollback, and "what did I change last Tuesday" come free.

## Start — 30 seconds

**1.** [**Use this template**](https://github.com/Fabbbou/pocket/generate) → name it → pick **Private**.

**2.** Clone it and wire it into your shell:

```sh
git clone https://github.com/<you>/<your-pocket>.git ~/pocket
echo '. "$HOME/pocket/load.sh"' >> ~/.bashrc    # or ~/.zshrc
exec $SHELL
```

**3.** Check it:

```sh
pocket_doctor      # confirms your repo is PRIVATE before you commit anything
```

`gs`, `gl`, `gco`, `gac`, `k`, `kns` now work. Edit `aliases.d/base.sh`, run `pocket_reload`, done.

## Your copy is private — use the template, don't fork

> **Don't fork this repo.** On GitHub, a fork of a public repo **cannot be made private** — it
> inherits the parent's visibility. Your aliases would be public the moment you push.

**Use this template** creates a brand-new repo that you can mark Private. That's the whole trick.

Prefer the CLI? This variant keeps pocket's history as an `upstream`, so future updates are a
plain `git pull`:

```sh
git clone https://github.com/Fabbbou/pocket.git ~/pocket
cd ~/pocket
git remote rename origin upstream
gh repo create my-pocket --private --source=. --remote=origin --push
```

Two layers of privacy — pick one per line you write:

| Where it goes | Committed? | Use it for |
|---|---|---|
| `aliases.d/*.sh`, `functions.d/*.sh`, `exports.d/*.sh` | yes, to **your private** repo | everything you want synced across your machines |
| `aliases.d/no_git/`, `functions.d/no_git/`, `exports.d/no_git/` | **never** (gitignored) | tokens, credential helpers, anything you don't want in git at all |

Both are loaded the same way. Run `pocket_doctor` any time you're unsure which side of the line
you're on.

## Sync across your machines

Your pocket is a normal git repo, so there's no sync feature to learn — only git:

```sh
# on a new machine
git clone git@github.com:<you>/<your-pocket>.git ~/pocket
echo '. "$HOME/pocket/load.sh"' >> ~/.bashrc

# pick up what you wrote elsewhere
cd ~/pocket && git pull && pocket_reload

# ship today's additions
cd ~/pocket && gac "add k9s aliases" && gp
```

Those last two use pocket's own `gac` and `gp`. It gets self-hosting fast.

## Staying up to date

Pocket is small and stable, but when it does change:

```sh
git remote add upstream https://github.com/Fabbbou/pocket.git   # once
git pull upstream main
```

A template copy starts with no shared history, so the **first** pull needs
`git pull upstream main --allow-unrelated-histories`. After that it's a normal pull.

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

Put anything private (hostnames, internal paths, credential helpers) in a `no_git/` folder: it is
loaded like the rest but never committed.

## Install

To install somewhere other than `~/pocket`, set `POCKET` before sourcing:

```sh
export POCKET="/your/path/to/pocket"
. "$POCKET/load.sh"
```

This works with any POSIX shell (bash, zsh, dash, sh). For plain `sh`, point the `ENV` variable at
`load.sh`.

### Gitconfig install

To use the git aliases from `gitconfig`:

```sh
pocket_setup_gitconfig
# or
git config --global include.path "$HOME/pocket/gitconfig"
# or
export POCKET="/your/path/to/pocket"
git config --global include.path "$POCKET/gitconfig"
```

## Usage

**Add an alias:** edit the right file in `aliases.d/`, or create a new one.

```sh
alias n='nano'
```

**Add a function:** add it to a file in `functions.d/`, or create `functions.d/<topic>.sh`.

```sh
mkcd() {
  mkdir -p "$1" && cd "$1" || return
}
```

Reload with `pocket_reload` (or `. ~/pocket/load.sh`), or open a new shell. `pocket_vscode` opens
the repo in VS Code.

### pocket commands

- `pocket_reload`: reload aliases, functions, and exports.
- `pocket_doctor`: show where pocket is installed, how many `no_git/` files it holds, and whether
  its origin repository is private. Exits non-zero if the repository is public.
- `pocket_vscode`: open the pocket directory in VS Code.
- `pocket_list_aliases`: list alias definitions grouped by source file.
- `pocket_list_exports`: list export declarations grouped by source file.
- `pocket_list_functions`: list function names in alphabetical order.
- `pocket_doc_function FUNCTION_NAME`: show the source path and documentation for each matching
  function.

The listings include `no_git` files. Aliases and exports are sorted within each file; file paths
are highlighted in terminal output. Listing exports can display private values.

Function documentation consists of the consecutive comment lines immediately before its
declaration. For example:

```sh
pocket_doc_function require
```

An undocumented function is reported as such, and an unknown name returns an error.

## Rules

- **POSIX only.** No bashisms: no `[[ ]]`, no arrays, no `${var//…}`, no `function` keyword, no
  `source` (use `.`). `local` is the one exception: dash, bash, zsh and busybox sh all support it.
- Only `*.sh` files are loaded.
- Keep files fast and side-effect free: they run in every new shell. Single-quote aliases that
  contain `$(…)` or `$VAR`, otherwise they run at load time instead of when you call them.

## CI

On every push and PR, `.github/workflows/posix-check.yml`:

1. runs `shellcheck --shell=sh` on every file, which catches bashisms;
2. runs `dash -n` on every file, a syntax check with no execution;
3. sources `load.sh` in `dash` for real, checks it prints nothing on stderr and that `require`,
   `pocket_doc_function` and `pocket_doctor` are defined.

Run the same checks locally:

```sh
shellcheck --shell=sh load.sh aliases.d/*.sh functions.d/*.sh exports.d/*.sh
for f in load.sh aliases.d/*.sh functions.d/*.sh exports.d/*.sh; do dash -n "$f"; done
POCKET="$PWD" dash -c '. ./load.sh && command -v require && command -v pocket_doc_function'
```

## License

MIT — see [LICENSE](LICENSE).
