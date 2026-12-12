# Going public

The steps before the GitHub repo is made public, in order. The CurseForge upload itself needs none
of them (the packager ships the add-on files, not the history), but the source link does.

## 1. The add-on's files

Already true on `main`, and kept so by CLAUDE.md rule 12: no file carries the author's personal name.
Code, comments, docs and tests say "the author" or "the player"; the TOC's Author is Sixhourz;
commits are signed Sixhourz with the GitHub no-reply email (CLAUDE.md rule 6).

## 2. The git history (the last step, the author's choice of 12 Dec)

Older commits still carry the name: in file contents, in commit messages and as the author name
on most commits. `tools/scrub_history.py` rewrites all of it on a fresh mirror copy with
git filter-repo. Its dry run on 12 Dec (282 commits, branches `main` and one thread branch, no
tags, no pull requests). The rewritten `main` holds exactly today's files (same tree id); only the
old commits change.

| Where | Before | After |
| --- | --- | --- |
| Lines of changes that carry the name | 2153 | 0 |
| Commit message lines | 114 | 0 |
| Author and committer entries | 475 | 0 |

What it changes: the name becomes "the author" / "the author's", the test character becomes
Testpal, the surname goes, and every commit made with the no-reply email is signed Sixhourz.
Claude's own commits keep their name. Every commit id changes, so every hash quoted in docs and
the CHANGELOG (for example "(613ef76)") stops pointing at anything; they are notes, not links.

## 3. The scrub and the rename (done 12 Dec, the author's go; the repo stays private)

New repos can't be made from a thread, so the author chose (12 Dec, 12:55 PM CT) to force-push the
rewritten history over the old repo and rename it `Sixhourz/FamiliarPad`; the `CF_API_TOKEN` secret
stayed with it. Run with `tools/scrub_history.py --push` after every other thread was paused and
with no `v*` tag. Every clone made before is stale. The PC's old clone was renamed
`C:\_git\Addons\Padline-old-history` (OLD_NAME_OK) and kept, untouched, as a backup that still holds
the old history: never push from it, delete it once it isn't needed. The PC now has
`C:\_git\Addons\FamiliarPad`, cloned from the new repo, and the AddOns link `FamiliarPad` points at it.
An old clone that pushes puts the whole old history back.

## 4. The day it goes public

1. GitHub keeps the old commits reachable by their id for a while after a force-push, and the docs
   quote old ids. Before making it public, ask GitHub Support to remove the cached views and run a
   garbage collection on `Sixhourz/FamiliarPad` (support.github.com, "Remove sensitive data"), and
   wait for their answer.
2. Make the repo public, then check on a fresh clone:
   `git log --all --format='%an %cn %B' | grep -ic <name>` gives 0, and so does
   `git log --all -p | grep -ic <name>`. Open one old id quoted in the CHANGELOG on GitHub: it
   should not be found.
3. Fill in Source and Issues on the CurseForge project.

## The tests' engine once the repo is public

The tests run in ForeverTwin, which stays private. CI checks it out with the `FOREVER_TWIN_TOKEN`
secret (`.github/actions/forevertwin`). A pull request from a fork gets no secret, so its tests stop
at that step's one error line ("The FOREVER_TWIN_TOKEN secret is missing"), by design: the author's
own pushes and branches still run in full.

## Before going public: every commit signed Sixhourz

A few commits on `main` were made under another author (for example the merge ebe7b27, signed
"Claude <noreply@anthropic.com>", 12 Dec), against CLAUDE.md rule 6. The scrub re-authors every commit
whose author is not Sixhourz with the no-reply email. Check with
`git log --format='%an <%ae>' | sort -u` before and after: only that one line may be left.
