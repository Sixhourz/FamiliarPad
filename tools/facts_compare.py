"""Check that splitting docs/GAME_FACTS.md into docs/facts/ lost and reworded nothing (restructure A2, promise 4).

Usage:  python tools/facts_compare.py <git ref of the last GAME_FACTS.md before the split>

Every line of the old file must be found, word for word, in docs/facts/*.md, as many times as it was
there. The only new lines allowed are the files' titles and a section heading with " (continued)" or
the index. Prints what is missing and what is new, and exits 1 if anything is missing.
"""
import collections
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def compare(old_text, new_texts):
    old = collections.Counter(line for line in old_text.splitlines() if line.strip())
    new = collections.Counter()
    for text in new_texts:
        new.update(line for line in text.splitlines() if line.strip())
    missing = old - new
    extra = new - old
    allowed = {line for line in extra if line.startswith("# ") or line.endswith(" (continued)")}
    return missing, collections.Counter({k: v for k, v in extra.items() if k not in allowed})


def main():
    ref = sys.argv[1]
    old = subprocess.run(["git", "show", f"{ref}:docs/GAME_FACTS.md"], cwd=ROOT, capture_output=True, text=True,
                         encoding="utf-8", check=True).stdout
    texts = [path.read_text(encoding="utf-8") for path in sorted((ROOT / "docs" / "facts").glob("*.md"))
             if path.name != "INDEX.md"]
    missing, extra = compare(old, texts)
    for line, count in missing.items():
        print(f"MISSING x{count}: {line[:120]}")
    for line, count in extra.items():
        print(f"NEW x{count}: {line[:120]}")
    print(f"{sum(collections.Counter(l for l in old.splitlines() if l.strip()).values())} lines before, "
          f"{len(missing)} missing, {len(extra)} new")
    sys.exit(1 if missing else 0)


if __name__ == "__main__":
    main()
