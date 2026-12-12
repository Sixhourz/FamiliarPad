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

## 3. The day it goes public: one move does the scrub and the rename

The rewritten history goes to a **new** private repo, `Sixhourz/FamiliarPad`, rather than being
force-pushed over the old one and the old one renamed. Why: GitHub keeps old commits reachable
by their id after a force-push, and the docs quote old ids, so a renamed old repo could still show
the name to anyone who opens one of them. A new repo has never held them. The old repo stays,
private, as the backup of the old history until the author deletes it.

1. The author says go. The coordinator stops every thread that pushes to the repo; nothing may
   push during the move.
2. No `v*` tag exists yet (`git ls-remote --tags origin` is empty). A tag would be moved by the
   rewrite and its push would start `.github/workflows/release.yml`, a second CurseForge upload.
3. A thread creates the empty private repo `Sixhourz/FamiliarPad` and runs, dry run first:

   ```
   pip install git-filter-repo
   python tools/scrub_history.py --name <First> --surname <Last>
   python tools/scrub_history.py --name <First> --surname <Last> --push --to https://github.com/Sixhourz/FamiliarPad.git
   ```

   The names are typed on the command line only; no file in the repo spells them. It refuses to
   push if any trace is left.
4. The same thread points `SOURCE` in `tools/scrub_history.py` and every link to the old repo at
   the new one, and pushes that to the new repo's `main`.
5. The author, on GitHub:
   - renames the old repo to `Padline-old` (Settings › General), so its name can't be mistaken (OLD_NAME_OK);
   - adds the `CF_API_TOKEN` secret to the new repo (Settings › Secrets and variables › Actions);
     secrets don't move with the history;
   - in Claude, Project settings › Resources: removes the old repo, adds `Sixhourz/FamiliarPad`.
6. Every clone made before is thrown away and cloned again, from the new repo: the PC's
   `C:\_git\Addons\Padline` (OLD_NAME_OK) becomes `C:\_git\Addons\FamiliarPad`, and the AddOns link
   `FamiliarPad` is re-made to point at it. An old clone that pushes puts the whole old history back.
7. Make the new repo public, then check on a fresh clone:
   `git log --all --format='%an %cn %B' | grep -ic <name>` gives 0, and so does
   `git log --all -p | grep -ic <name>`.
8. Later, once all is well: the author deletes `Padline-old` (OLD_NAME_OK).
