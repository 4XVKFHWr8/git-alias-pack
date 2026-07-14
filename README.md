# git-alias-pack

A curated git alias pack plus a pre-push guard that blocks non-fast-forward
updates to protected branches. The aliases live in a standalone
`git/aliases.gitconfig` fragment that you include from your own configuration,
so nothing in an existing `~/.gitconfig` is rewritten.

## Quick start

```sh
git clone https://github.com/4XVKFHWr8/git-alias-pack ~/src/git-alias-pack
cd ~/src/git-alias-pack
./bin/install.sh --dry-run
./bin/install.sh --apply
```

The installer reports the include block it would add before writing:

```text
$ ./bin/install.sh --dry-run
target: /home/user/.gitconfig
include.path = /home/user/src/git-alias-pack/git/aliases.gitconfig
guard: /home/user/src/git-alias-pack/bin/git-guard.sh
status: pending (rerun with --apply)
```

## How it works

`bin/install.sh` resolves the repository root, verifies that the fragment and
the guard exist, and appends one `[include]` stanza to the target file.
Re-running it is idempotent: an identical include path reports
`status: unchanged` and no bytes are written.

The guard is a `pre-push` hook. Git sends one line per ref on stdin in the form
`<local ref> <local sha> <remote ref> <remote sha>`. The guard ignores branch
creation, allows fast-forward updates, and rejects everything else when the
destination matches the protected pattern.

## Aliases

| Alias | Expansion | Note |
| --- | --- | --- |
| `st` | `status --short --branch` | compact status |
| `lg` | `log --graph` | one-line graph |
| `last` | `log -1 --stat` | previous commit |
| `unstage` | `restore --staged` | undo `git add` |
| `wip` | `commit --all -m wip` | scratch checkpoint |
| `fixup` | `commit --fixup` | autosquash helper |
| `rb` | `rebase -i --autosquash` | tidy history |

## Configuration

| Variable | Default | Meaning |
| --- | --- | --- |
| `GIT_GUARD_PROTECTED` | `^refs/heads/(main\|master\|release/.*)$` | refs the guard protects |
| `GIT_GUARD_ALLOW_FORCE` | `0` | set to `1` to bypass once |
| `GIT_CONFIG_TARGET` | `$HOME/.gitconfig` | file the installer edits |

Exit codes: `0` update allowed, `1` update refused, `2` malformed hook input.

## Development and tests

```sh
./tests/run-tests.sh
```

The suite runs `bash -n` over every shell entry point, validates
`schemas/aliases.schema.json` with the Python standard library, and exercises
the guard against a stub `git` for the fast-forward, forced, new-branch, and
malformed-input cases.

## Limitations

The guard is advisory: `git push --no-verify` skips it, and server-side
protection remains the only enforceable control. Windows is untested. See
`docs/notes.md` for the reasoning and `LICENSE` for terms.
