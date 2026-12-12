"""The release check (tools/release_check.py): which tags upload as what, and what stops a release."""
import importlib.util
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent


def load(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / "tools" / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def run():
    check = load("release_check")
    changelog = load("changelog_section")
    failures, checks = [], 0

    def expect(ok, text):
        nonlocal checks
        checks += 1
        if not ok:
            failures.append(text)

    for tag, kind in (("v0.1.0-beta", "Beta"), ("v1.0.0-beta.1", "Beta"), ("v1.0.0-alpha.2", "Alpha"), ("v1.0.0", "Release")):
        expect(check.release_type(tag) == kind, f"{tag} should upload as {kind}")
        expect(check.TAG.match(tag), f"{tag} should be a good tag")
    for tag in ("1.0.0", "v1.0", "v1.0.0-rc1", "vbeta"):
        expect(not check.TAG.match(tag), f"{tag} should be refused")

    good = "## Title: FamiliarPad\n## X-Curse-Project-ID: 123456\n"
    expect(check.problems("v1.0.0-beta.1", good, "token") == [], "a good release should pass")
    expect(check.project_id(good) == "123456", "project id should be read from the TOC")
    expect(len(check.problems("v1.0.0-beta.1", good, "")) == 1, "a missing token should stop it")
    expect(len(check.problems("v1.0.0-beta.1", "## X-Curse-Project-ID: 0\n", "t")) == 1, "the placeholder id 0 should stop it")
    expect(len(check.problems("v1.0.0-beta.1", "## Title: x\n", "t")) == 1, "no id line should stop it")

    toc = (ROOT / "FamiliarPad.toc").read_text(encoding="utf-8")
    expect(check.project_id(toc) is not None, "FamiliarPad.toc needs its '## X-Curse-Project-ID:' line")

    notes = "# Changelog\n\n## 0.1.0-beta\n- a\n\n## 0.0.9\n- b\n"
    expect(changelog.section(notes, "0.1.0-beta") == "## 0.1.0-beta\n- a\n", "the tag's changelog section alone")
    expect(changelog.section(notes, "1.0.0") is None, "a tag with no section is refused")

    workflow = (ROOT / ".github" / "workflows" / "release.yml").read_text(encoding="utf-8")
    order = [workflow.find(step) for step in ("tests/verify.py", "tools/release_check.py", "tools/changelog_section.py", "BigWigsMods/packager")]
    expect(-1 not in order and order == sorted(order), "release.yml: tests, release check, changelog, then the packager")
    return failures, checks
