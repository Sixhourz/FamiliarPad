"""The Forever API check on this add-on: every C_ function it calls and every event it listens for must be
in the live build's API documentation (ForeverTwin's tools/api_check.py, which says how it is checked).

Usage:  python tests/api_check.py     (also run by python .githooks/guard.py test)
Finds the twin in FOREVER_TWIN, else ../ForeverTwin or ../forevertwin. Skips with a line when there is no
twin or no index yet: python tools/fetch_api_docs.py in the twin makes it. An exception the game has but
its documentation lacks goes in api_allow.txt at the add-on's root, one name a line, with the reason after #.
"""
import os
import pathlib
import subprocess
import sys

ADDON = pathlib.Path(__file__).resolve().parent.parent

for place in filter(None, [os.environ.get("FOREVER_TWIN"), ADDON.parent / "ForeverTwin", ADDON.parent / "forevertwin"]):
    tool = pathlib.Path(place) / "tools" / "api_check.py"
    if tool.exists():
        sys.exit(subprocess.call([sys.executable, str(tool), str(ADDON)]))
print("skip api check: ForeverTwin not found (set FOREVER_TWIN, or clone it next to this add-on)")
