#!/usr/bin/env python3
"""The repo's git hooks: stop a commit or push that breaks the project's standing rules.

    python .githooks/guard.py test        run the repo's tests and record that this exact tree passed

The hooks (pre-commit, commit-msg, pre-push) call this file. A push is stopped when:
  - a commit's author is not the one in .githooks/config.json,
  - a release tag (v*) is pushed without ADDONS_RELEASE_OK=1 (set it only after the author's written go),
  - the pushed tree has not passed the tests (it runs them if no pass is recorded for that tree),
  - a commit message breaks the standard Git form (checked at commit: subject of 50 characters or fewer,
    no full stop, a blank line, body wrapped at 72, what changed and why rather than who asked),
  - "private_names" is on and a name from `git config --get-all addons.privatename` shows in an added
    line, a commit message or an author. The names live in git config, never in a repo file.
Never bypass with --no-verify. Turned on per clone by `git config core.hooksPath .githooks`.
"""
import json, os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ZERO = "0" * 40


def git(*args, check=True, env=None):
    r = subprocess.run(["git", *args], capture_output=True, text=True, env=env)
    if check and r.returncode != 0:
        raise SystemExit(f"[guard] git {' '.join(args)} failed: {r.stderr.strip()}")
    return r.stdout


ROOT = git("rev-parse", "--show-toplevel").strip()
CONFIG = json.load(open(os.path.join(HERE, "config.json"), encoding="utf-8"))
STAMP = os.path.join(git("rev-parse", "--absolute-git-dir").strip(), "addons-tests-passed")


def stop(lines):
    print("[guard] Stopped:", file=sys.stderr)
    for line in lines:
        print("  - " + line, file=sys.stderr)
    sys.exit(1)


def names():
    if not CONFIG.get("private_names"):
        return []
    out = git("config", "--get-all", "addons.privatename", check=False)
    return [n.strip().lower() for n in out.splitlines() if n.strip()]


SESSION_LINK = re.compile(r"^\s*Claude-Session:|claude\.ai/code/session_", re.I | re.M)


def link_hits(text, where):
    if SESSION_LINK.search(text):
        return [f"{where} carries a Claude-Session line or claude.ai session link: take it out "
                "(keep Co-Authored-By)"]
    return []


# Standard Git messages: an imperative subject of 50 characters or fewer, a blank line, then a body
# wrapped at 72 that says what changed and why. Never the conversation that led to it.
TALK = re.compile(r"\bthe author(?:'s)? (?:said|says|asked|wants|wanted|approved|OK'd|chose|picked)\b"
                  r"|\bhe (?:said|asked|wants|wanted|approved)\b|\byou asked\b|\bas asked\b", re.I)
TRAILER = re.compile(r"^[A-Za-z][\w-]*: \S")


def style_hits(text):
    lines = text.rstrip().splitlines()
    if not lines or re.match(r"(Merge|Revert|fixup!|squash!|amend!)", lines[0]):
        return []
    subject, problems = lines[0], []
    if len(subject) > 50:
        problems.append(f"the subject is {len(subject)} characters: keep it to 50 or fewer, "
                        "in the imperative (\"Add the API check\", not \"Added ...\")")
    if subject.endswith("."):
        problems.append("the subject ends with a full stop: take it out")
    if len(lines) > 1 and lines[1].strip():
        problems.append("the second line must be blank, between the subject and the body")
    for number, line in enumerate(lines[2:], 3):
        if len(line) > 72 and not TRAILER.match(line) and "://" not in line:
            problems.append(f"line {number} is {len(line)} characters: wrap the body at 72")
            break
    people = git("config", "--get-all", "addons.privatename", check=False).split()
    if TALK.search(text) or any(re.search(r"\b" + re.escape(n) + r"\b", text, re.I) for n in people):
        problems.append("the message retells the conversation (who said or asked what): "
                        "say what changed and why instead")
    return problems


def name_hits(text, where):
    low = text.lower()
    return [f"a private name shows in {where} (write \"the author\" instead)" for n in names() if n in low][:1]


def author_problem(ident, where):
    want = CONFIG.get("author")
    if want and not ident.startswith(want):
        return [f"{where}: author is \"{ident}\", must be \"{want}\" "
                f"(git config user.name / user.email in this clone, or git commit --amend --reset-author)"]
    return []


def worktree_tree():
    """Tree of the working copy as it is now (tracked and new files, ignored ones left out)."""
    with tempfile.TemporaryDirectory() as tmp:
        env = dict(os.environ, GIT_INDEX_FILE=os.path.join(tmp, "index"))
        subprocess.run(["git", "read-tree", "HEAD"], cwd=ROOT, env=env, capture_output=True)
        subprocess.run(["git", "add", "-A"], cwd=ROOT, env=env, capture_output=True, check=True)
        return subprocess.run(["git", "write-tree"], cwd=ROOT, env=env, capture_output=True,
                              text=True, check=True).stdout.strip()


def run_tests():
    tree = worktree_tree()
    print(f"[guard] running the tests: {CONFIG['test']}", file=sys.stderr)
    code = subprocess.run(CONFIG["test"], shell=True, cwd=ROOT).returncode
    if code == 0:
        with open(STAMP, "w") as f:
            f.write(tree + "\n")
        print(f"[guard] tests passed; recorded for tree {tree[:10]}", file=sys.stderr)
    return code


def passed(tree):
    try:
        return open(STAMP).read().split()[0] == tree
    except (OSError, IndexError):
        return False


def pre_commit():
    problems = author_problem(git("var", "GIT_AUTHOR_IDENT").rsplit(" ", 2)[0], "this commit")
    if names():
        added = "\n".join(l[1:] for l in git("diff", "--cached", "-U0", "--no-color").splitlines()
                          if l.startswith("+") and not l.startswith("+++"))
        problems += name_hits(added, "the staged changes")
    if problems:
        stop(problems)


def commit_msg(path):
    text = open(path, encoding="utf-8", errors="replace").read()
    text = "\n".join(l for l in text.splitlines() if not l.startswith("#"))
    problems = (link_hits(text, "the commit message") + name_hits(text, "the commit message")
                + style_hits(text))
    if problems:
        stop(problems)


def pre_push():
    problems = []
    for line in sys.stdin.read().splitlines():
        parts = line.split()
        if len(parts) != 4:
            continue
        local_ref, local_sha, remote_ref, remote_sha = parts
        if local_sha == ZERO:
            continue  # a delete
        if remote_ref.startswith("refs/tags/"):
            if re.match(r"refs/tags/v\d", remote_ref) and os.environ.get("ADDONS_RELEASE_OK") != "1":
                problems.append(f"{remote_ref[10:]} is a release tag: it publishes to players. Only with the "
                                "author's written go, then push it with ADDONS_RELEASE_OK=1")
            continue
        since = ["--not", "--remotes"] if remote_sha == ZERO else [f"^{remote_sha}"]
        for c in git("rev-list", local_sha, *since).split():
            author = git("log", "-1", "--format=%an <%ae>", c).strip()
            problems += author_problem(author, f"commit {c[:10]}")
            problems += link_hits(git("log", "-1", "--format=%B", c), f"commit {c[:10]}")
            if names():
                problems += name_hits(git("log", "-1", "--format=%an%n%cn%n%B", c), f"commit {c[:10]}")
        if names() and remote_sha != ZERO:
            added = "\n".join(l[1:] for l in git("diff", "-U0", "--no-color", remote_sha, local_sha).splitlines()
                              if l.startswith("+") and not l.startswith("+++"))
            problems += name_hits(added, f"the changes pushed to {remote_ref}")
        tree = git("rev-parse", f"{local_sha}^{{tree}}").strip()
        if not passed(tree):
            if worktree_tree() != tree:
                problems.append(f"{local_ref} has no recorded test pass, and the working copy differs from it: "
                                "commit everything, then run `python .githooks/guard.py test`")
            elif run_tests() != 0:
                problems.append("the tests failed: fix them before pushing")
    if problems:
        stop(problems)


if __name__ == "__main__":
    os.chdir(ROOT)
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "test":
        sys.exit(run_tests())
    elif cmd == "pre-commit":
        pre_commit()
    elif cmd == "commit-msg":
        commit_msg(sys.argv[2])
    elif cmd == "pre-push":
        pre_push()
    else:
        print(__doc__)
