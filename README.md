# git-alias-pack

Curated git aliases plus a pre-push guard that stops force pushes to protected branches. Everything is plain git config and bash, so there is nothing to install beyond git itself.

## Quick start

```
git clone https://github.com/hivanu/git-alias-pack.git ~/.git-aliases
git config --global include.path ~/.git-aliases/.gitconfig
~/.git-aliases/bin/git-alias-report
```

The include line keeps these aliases separate from your own `~/.gitconfig`.

## Aliases

| Alias | Expands to | Use |
| --- | --- | --- |
| `st` | `status -sb` | short status |
| `co` | `checkout` | switch branches |
| `br` | `branch --sort=-committerdate` | recent branches first |
| `cm` | `commit -m` | one-line commit |
| `ca` | `commit --amend --no-edit` | amend without editing |
| `unstage` | `reset HEAD --` | drop from index |
| `last` | `log -1 --stat` | inspect the tip |
| `lg` | `log --oneline --graph --decorate -20` | compact graph |
| `who` | `shortlog -sne --no-merges` | author counts |
| `aliases` | `config --get-regexp ^alias\.` | list every alias |

## Guard flags

`bin/git-guard` reads refs from stdin exactly like a `pre-push` hook.

| Config key | Default | Meaning |
| --- | --- | --- |
| `guard.mode` | `warn` | `block`, `warn` or `off` |
| `guard.protectedBranches` | `main master release` | branches checked for rewrites |

| Exit code | Meaning |
| --- | --- |
| 0 | push allowed |
| 1 | protected branch rewrite rejected |
| 2 | invalid mode or missing config |

Install it for one repository:

```
cp bin/git-guard .git/hooks/pre-push
chmod +x .git/hooks/pre-push
```

## Sample run

```
$ bin/git-alias-report
aliases: 10

  st           status -sb
  co           checkout
  lg           log --oneline --graph --decorate -20
```

```
$ GUARD_CONFIG=config/guard.toml bin/git-guard < refs.txt
git-guard: force push to protected branch main
git-guard: 1 warning(s); push continues in warn mode
```

## Tests

```
bash tests/run.sh
```

The suite checks script syntax, runs shellcheck when it is installed, parses `config/guard.toml` with the Python standard library, and exercises block, warn and off modes against a throwaway repository.
