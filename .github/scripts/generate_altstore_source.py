#!/usr/bin/env python3
"""Generate an AltStore / SideStore source (altstore-source.json) for Magpie Remote.

The resulting file is uploaded as a release asset, so the stable source URL is:
    https://github.com/<owner>/<repo>/releases/latest/download/altstore-source.json

Previous versions are carried over from the last published source (if any) so
AltStore can show version history.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import sys

BUNDLE_ID = "app.magpie.remote"
APP_NAME = "Magpie Remote"
TINT = "#0A84FF"
MIN_OS = "26.0"
MAX_VERSIONS = 10
LOCAL_NETWORK_USAGE = (
    "Magpie Remote needs local network access to reach your magpie gateway "
    "and manage your models and accounts."
)


def load_previous(path: str | None) -> list[dict]:
    if not path or not os.path.isfile(path):
        return []
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        for app in data.get("apps", []):
            if app.get("bundleIdentifier") == BUNDLE_ID:
                return list(app.get("versions", []))
    except (OSError, ValueError) as exc:  # corrupt / not JSON (e.g. 404 page)
        print(f"Ignoring previous source: {exc}", file=sys.stderr)
    return []


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--repo", required=True, help="owner/name")
    p.add_argument("--version", required=True)
    p.add_argument("--build", required=True, help="CFBundleVersion")
    p.add_argument("--ipa", required=True)
    p.add_argument("--notes", help="release notes file")
    p.add_argument("--previous", help="previously published source JSON")
    p.add_argument("--output", default="altstore-source.json")
    a = p.parse_args()

    owner = a.repo.split("/")[0]
    base = f"https://github.com/{a.repo}"
    raw = f"https://raw.githubusercontent.com/{a.repo}/main"
    icon = f"{raw}/MagpieRemote/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"

    notes = ""
    if a.notes and os.path.isfile(a.notes):
        with open(a.notes, encoding="utf-8") as f:
            notes = f.read().strip()

    current = {
        "version": a.version,
        "buildVersion": str(a.build),
        "date": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "localizedDescription": notes or f"{APP_NAME} {a.version}",
        "downloadURL": f"{base}/releases/download/v{a.version}/MagpieRemote.ipa",
        "size": os.path.getsize(a.ipa),
        "minOSVersion": MIN_OS,
    }

    history = [v for v in load_previous(a.previous) if v.get("version") != a.version]
    versions = ([current] + history)[:MAX_VERSIONS]

    source = {
        "name": APP_NAME,
        "identifier": f"{BUNDLE_ID}.source",
        "subtitle": "Native iOS / iPadOS client for magpie.",
        "description": "Official AltStore / SideStore source for Magpie Remote, "
        "updated automatically by GitHub Actions on every release.",
        "iconURL": icon,
        "website": base,
        "tintColor": TINT,
        "apps": [
            {
                "name": APP_NAME,
                "bundleIdentifier": BUNDLE_ID,
                "developerName": owner,
                "subtitle": "A native control center for magpie.",
                "localizedDescription": (
                    "Magpie Remote brings the daily operations of magpie "
                    "(https://github.com/yetone/magpie) to iPhone and iPad: live "
                    "routing decisions, agent default models, platform quota "
                    "check-ins, and session transcripts."
                ),
                "iconURL": icon,
                "tintColor": TINT,
                "category": "developer",
                "screenshots": [],
                "versions": versions,
                "appPermissions": {
                    "entitlements": [],
                    "privacy": {"NSLocalNetworkUsageDescription": LOCAL_NETWORK_USAGE},
                },
                # Legacy fields for older AltStore / SideStore clients.
                "version": current["version"],
                "versionDate": current["date"],
                "versionDescription": current["localizedDescription"],
                "downloadURL": current["downloadURL"],
                "size": current["size"],
            }
        ],
        "news": [],
    }

    with open(a.output, "w", encoding="utf-8") as f:
        json.dump(source, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Wrote {a.output} ({len(versions)} version(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main())
