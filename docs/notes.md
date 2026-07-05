# Design notes

## Scope

The pack is split into a data fragment (`git/aliases.gitconfig`) and two
executables. Aliases are configuration rather than code: they are reviewed as
a diff, merged by Git itself, and removed by deleting one include line.

## Fast-forward as the safety predicate

A push is safe when the remote tip is an ancestor of the local tip. Git
expresses this as `git merge-base --is-ancestor <remote> <local>`; the guard
treats a non-zero exit as a rewrite. Branch creation is detected by the
all-zero object id that Git sends for a ref that does not exist remotely, and
is allowed without further inspection.

## Threat model

The hook protects against habit, not adversaries. `--no-verify`, a different
client, or a machine without the hook all bypass it. The enforceable control
is server-side branch protection, which should stay enabled regardless of
this repository.

## Ordering

`install.sh` appends a single `[include]` stanza instead of editing existing
keys, so the fragment never silently replaces a user alias with the same name.
Later includes win in Git, which means a user can shadow any alias by placing
their own definition after the include.

## Open questions

Whether the guard should also reject deletions of protected refs is left
undecided; the current revision allows them, since a deletion is visible and
recoverable from the server reflog.
