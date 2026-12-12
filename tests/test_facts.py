"""The facts about the game (docs/facts/): each file under 10 KB, each listed once in INDEX.md, and
docs/GAME_FACTS.md only a pointer to them (restructure A2)."""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
FACTS = ROOT / "docs" / "facts"
LIMIT = 10 * 1024


def run():
    failures, checks = [], 0

    def expect(ok, text):
        nonlocal checks
        checks += 1
        if not ok:
            failures.append(text)

    files = sorted(path.name for path in FACTS.glob("*.md") if path.name != "INDEX.md")
    index = (FACTS / "INDEX.md").read_text(encoding="utf-8")
    listed = re.findall(r"^- \[([^\]]+)\]\(([^)]+)\): \S", index, re.M)
    names = [link for _, link in listed]
    for name in files:
        size = len((FACTS / name).read_bytes())
        expect(size < LIMIT, f"docs/facts/{name} is {size} bytes: split it under 10 KB and list the new file in INDEX.md")
        expect(names.count(name) == 1, f"docs/facts/{name} should be listed once in docs/facts/INDEX.md, with when to read it")
    for name in names:
        expect(name in files, f"docs/facts/INDEX.md lists {name}, which isn't there")
    # (A fact's Twin line names a test of FamiliarPad's: that file has a check with those words. Words cut
    # with "..." are matched up to it. ForeverTwin's tests are checked in that repo.)
    for name in files:
        for line in (FACTS / name).read_text(encoding="utf-8").splitlines():
            if not line.strip().startswith("Twin:"):
                continue
            for test, words in re.findall(r'(?<!ForeverTwin )tests/(test_\w+\.lua) "([^"]+)"', line):
                path = ROOT / "tests" / test
                part = words.split(" ...")[0]
                expect(path.exists() and part in path.read_text(encoding="utf-8"),
                       f"docs/facts/{name}: its Twin names {test} \"{words}\", which isn't there")
    old = (ROOT / "docs" / "GAME_FACTS.md").read_text(encoding="utf-8")
    expect(len(old.encode()) < 2048 and "facts/INDEX.md" in old,
           "docs/GAME_FACTS.md is only a pointer to docs/facts/INDEX.md now: a new fact goes into its subject's file")
    return failures, checks
