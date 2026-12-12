"""Takes the author's personal name out of the whole git history, the last step before the repo
goes public (docs/PUBLISH.md says when and how).

What it rewrites, in every commit on every branch and tag:
- file contents: the name becomes "the author" ("the author's"), the test character's name becomes
  Testpal, the surname is removed;
- commit messages: the same words;
- author and committer names: every commit with the GitHub no-reply email is signed Sixhourz.

It works on a fresh mirror clone in a temporary folder, never on a working clone, and only
pushes with --push. Every commit id changes, so every other clone must be thrown away after.

    pip install git-filter-repo
    python tools/scrub_history.py --name <First> --surname <Last>            # dry run: rewrite a copy
    python tools/scrub_history.py --name <First> --surname <Last> --push     # then force-push it all
    ... --push --to https://github.com/Sixhourz/FamiliarPad.git                # or to a new empty repo

The names are typed on the command line, never kept in a file, so the repo never spells them.
Earlier versions of tests/verify.py and of this file spelled them in two pieces ("ab" + "cd");
those pieces are rewritten too.
"""
import argparse
import pathlib
import subprocess
import sys
import tempfile

SOURCE = "https://github.com/Sixhourz/Padline.git"  # the repo's name until it is renamed: OLD_NAME_OK
NAME = SURNAME = ""  # set from --name and --surname
EMAIL = "50267605+Sixhourz@users.noreply.github.com"


def git(*args, cwd, capture=False):
    result = subprocess.run(["git", *args], cwd=cwd, check=True, text=True,
                            capture_output=capture, encoding="utf-8", errors="replace")
    return result.stdout if capture else None


def count(repo, extra=()):
    """How often the name shows in contents (every blob of every commit), messages and authors."""
    import re as _re
    pattern = "(?i)(" + "|".join([NAME, SURNAME] + [_re.escape(piece) for piece in extra]) + ")"
    contents = git("log", "--all", "-p", "--format=", cwd=repo, capture=True)
    messages = git("log", "--all", "--format=%B", cwd=repo, capture=True)
    people = git("log", "--all", "--format=%an <%ae>%n%cn <%ce>", cwd=repo, capture=True)
    import re
    return {
        "lines in changes": sum(1 for line in contents.splitlines() if re.search(pattern, line)),
        "message lines": sum(1 for line in messages.splitlines() if re.search(pattern, line)),
        "author/committer entries": sum(1 for line in people.splitlines() if re.search(pattern, line)),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--name", required=True, help="the first name to take out")
    parser.add_argument("--surname", required=True, help="the surname to take out")
    parser.add_argument("--push", action="store_true", help="force-push the rewritten history")
    parser.add_argument("--from", dest="source", default=SOURCE)
    parser.add_argument("--to", default=None, help="push somewhere else (a new empty repo)")
    args = parser.parse_args()
    global NAME, SURNAME
    NAME, SURNAME = args.name.strip().capitalize(), args.surname.strip().capitalize()

    work = pathlib.Path(tempfile.mkdtemp(prefix="scrub-"))
    repo = work / "repo.git"
    git("clone", "--mirror", args.source, str(repo), cwd=work)
    def pieces(word, cut):
        return [f'"{word[:cut]}" + "{word[cut:]}"', f'"{word[:cut].lower()}" + "{word[cut:]}"']
    split = pieces(NAME, 2) + pieces(SURNAME, 3)
    before = count(repo, split)
    commits = git("rev-list", "--all", "--count", cwd=repo, capture=True).strip()
    refs = git("for-each-ref", "--format=%(refname)", cwd=repo, capture=True).split()

    replace = work / "replace.txt"
    replace.write_text("\n".join([f"{piece}==>\"\"" for piece in split] + [
        f"{NAME}pal==>Testpal",
        f"regex:\\b{NAME} {SURNAME}\\b==>Sixhourz",
        f"regex:\\b{NAME}'s\\b==>the author's",
        f"regex:(?i)\\b{NAME}\\b==>the author",
        f"regex:(?i){SURNAME}==>",
    ]) + "\n", encoding="utf-8")
    mailmap = work / "mailmap.txt"
    mailmap.write_text(f"Sixhourz <{EMAIL}> <{EMAIL}>\n", encoding="utf-8")

    subprocess.run([sys.executable, "-m", "git_filter_repo", "--force",
                    "--replace-text", str(replace), "--replace-message", str(replace),
                    "--mailmap", str(mailmap)], cwd=repo, check=True)
    after = count(repo, split)

    print(f"\nCopy: {repo}\nCommits rewritten: {commits}\nRefs: {', '.join(refs)}")
    for key in before:
        print(f"  {key}: {before[key]} before, {after[key]} after")
    if any(after.values()):
        sys.exit("The name is still there after the rewrite: nothing pushed.")
    if not args.push:
        print("Dry run: nothing pushed. Add --push to force-push every branch and tag.")
        return
    target = args.to or args.source
    git("remote", "add", "origin", target, cwd=repo)
    git("push", "--force", "origin", "refs/heads/*:refs/heads/*", cwd=repo)
    git("push", "--force", "--tags", "origin", cwd=repo)
    print(f"Pushed to {target}. Every other clone must now be thrown away and cloned again.")


if __name__ == "__main__":
    main()
