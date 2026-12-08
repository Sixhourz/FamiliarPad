"""Rewrite a changelog so it holds only one release's section.

Usage: python tools/changelog_section.py 1.2.0 CHANGELOG.md
Runs in the release workflow only; the committed CHANGELOG.md keeps every section.
"""
import sys


def section(text, version):
    lines = text.splitlines()
    start = None
    for i, line in enumerate(lines):
        if line.startswith("## "):
            if start is not None:
                return "\n".join(lines[start:i]).rstrip() + "\n"
            if line[3:].strip().lstrip("v") == version:
                start = i
    if start is None:
        return None
    return "\n".join(lines[start:]).rstrip() + "\n"


def main():
    version, path = sys.argv[1], sys.argv[2]
    with open(path, encoding="utf-8") as f:
        notes = section(f.read(), version)
    if notes is None:
        sys.exit(f"{path} has no '## {version}' section; rename '## Unreleased' before tagging.")
    with open(path, "w", encoding="utf-8") as f:
        f.write(notes)


if __name__ == "__main__":
    main()
