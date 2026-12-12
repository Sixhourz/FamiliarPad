# Going public

The steps before the GitHub repo is made public, in order. The CurseForge upload itself needs none
of them (the packager ships the add-on files, not the history), but the source link does.

## 1. The add-on's files

Already true on `main` and held by `tests/verify.py`: no file carries the author's personal name.
Code, comments, docs and tests say "the author" or "the player"; the TOC's Author is Sixhourz;
commits are signed Sixhourz with the GitHub no-reply email (CLAUDE.md rule 6).

## 2. The git history (the last step, the author's choice of 12 Dec)

Older commits still carry the name: in file contents, in commit messages and as the author name
on most commits. `tools/scrub_history.py` rewrites all of it on a fresh mirror copy with
git filter-repo. Its dry run on 12 Dec (263 commits, branches `main` and one thread branch, no tags):

| Where | Before | After |
| --- | --- | --- |
| Lines of changes that carry the name | 2153 | 0 |
| Commit message lines | 114 | 0 |
| Author and committer entries | 475 | 0 |

What it changes: the name becomes "the author" / "the author's", the test character becomes
Testpal, the surname goes, and every commit made with the no-reply email is signed Sixhourz.
Claude's own commits keep their name. Every commit id changes, so every hash quoted in docs and
the CHANGELOG (for example "(613ef76)") stops pointing at anything; they are notes, not links.

Steps, on the day the repo goes public:

1. Stop every thread that pushes to FamiliarPad; nothing may push during the rewrite.
2. No `v*` tag should exist yet. If one does, the rewrite moves it to its new commit, and a forced
   tag push starts `.github/workflows/release.yml`, which uploads to CurseForge again: delete the
   release's tags on GitHub first, or rename the workflow's trigger for the day. `tests.yml`
   runs once on the forced push of `main`; that is harmless.
3. Dry run, then the push:

   ```
   pip install git-filter-repo
   python tools/scrub_history.py --name <First> --surname <Last>          # dry run, pushes nothing
   python tools/scrub_history.py --name <First> --surname <Last> --push   # force-pushes it all
   ```

   The names are typed on the command line only; no file in the repo spells them (verify.py keeps
   only their SHA-256). It refuses to push if any trace is left. If the repo is renamed or moved to a new empty repo
   at the same time, add `--to https://github.com/Sixhourz/FamiliarPad.git`; a new repo also
   leaves no old commit reachable on GitHub by its id (see 5).
4. Every clone made before is thrown away and cloned again: the PC's `C:\_git\Addons\Padline` (OLD_NAME_OK)
   (the AddOns link points at it, so re-make the junction to the new clone), and any cloud
   thread's. An old clone that pushes puts the whole old history back.
5. GitHub keeps old commits reachable by their id for a while after a force-push. Pull requests
   keep them for good; there were none on 12 Dec. To be sure nothing is left, either push to a
   new repo (step 3's `--to`) and delete the old one, or ask GitHub Support to run a garbage
   collection on the old repo.
6. Make the repo public, then check: `git log --all --format='%an %cn %B' | grep -ic <name>`
   on a fresh clone gives 0.
