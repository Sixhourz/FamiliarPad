"""Stops a release before anything is uploaded if it can't reach CurseForge the right way.

Usage: python tools/release_check.py v1.0.0-beta.1 FamiliarPad.toc
Runs in .github/workflows/release.yml, before the packager. It checks:
- the tag is vX.Y.Z, vX.Y.Z-beta(.N) or vX.Y.Z-alpha(.N);
- FamiliarPad.toc has a real CurseForge project id (## X-Curse-Project-ID: a number, not 0);
- the CF_API_TOKEN secret reached the job (as CF_API_KEY);
and says which kind of file CurseForge gets. The packager decides that from the tag the same way:
a tag with "alpha" in it is an Alpha, with "beta" a Beta, anything else a Release.
"""
import os
import re
import sys

TAG = re.compile(r"^v\d+\.\d+\.\d+(-(alpha|beta)(\.\d+)?)?$")


def release_type(tag):
    lowered = tag.lower()
    if "alpha" in lowered:
        return "Alpha"
    if "beta" in lowered:
        return "Beta"
    return "Release"


def project_id(toc_text):
    for line in toc_text.splitlines():
        match = re.match(r"^##\s*X-Curse-Project-ID:\s*(\S*)\s*$", line)
        if match:
            return match.group(1)
    return None


def problems(tag, toc_text, token):
    found = []
    if not TAG.match(tag):
        found.append(f"tag {tag!r} isn't vX.Y.Z, vX.Y.Z-beta.N or vX.Y.Z-alpha.N")
    pid = project_id(toc_text)
    if pid is None:
        found.append("FamiliarPad.toc has no '## X-Curse-Project-ID:' line")
    elif not pid.isdigit() or int(pid) == 0:
        found.append(f"FamiliarPad.toc's X-Curse-Project-ID is {pid!r}: put the CurseForge project's id there")
    if not token:
        found.append("the CF_API_TOKEN secret is missing (repo Settings › Secrets and variables › Actions)")
    return found


def main():
    tag, toc = sys.argv[1], sys.argv[2]
    with open(toc, encoding="utf-8") as f:
        text = f.read()
    found = problems(tag, text, os.environ.get("CF_API_KEY", ""))
    if found:
        sys.exit("Release stopped, nothing uploaded:\n- " + "\n- ".join(found))
    print(f"{tag} uploads to CurseForge project {project_id(text)} as a {release_type(tag)}.")


if __name__ == "__main__":
    main()
