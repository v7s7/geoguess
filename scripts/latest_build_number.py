#!/usr/bin/env python3
"""Ask App Store Connect for the highest build number it already has.

The build number in pubspec.yaml is not authoritative. Builds get uploaded from
other machines, from CI, or by hand, and the local file quietly falls behind —
ours said 3 while App Store Connect was already on 11. Incrementing the local
value then produces a 409 after a full archive has been built, which is an
expensive way to learn the number was wrong.

Prints the highest build number for the given marketing version, and exits 0.
A brand-new marketing version legitimately has none, and prints 0 — that is a
real answer, not a failure.

Failures (network, credentials, unknown app) print nothing on stdout and exit
non-zero. Callers must branch on the exit code, never on the value: printing 0
for both "no builds yet" and "could not ask" makes the two indistinguishable,
and a caller that guesses wrong either refuses to build a new version or
uploads a duplicate.

With --check-version it instead reports the highest *marketing* version App
Store Connect holds. That guards a subtler failure: build numbers only have to
be unique within a marketing version, so uploading 1.2.0+14 while 1.3.0 is
already on TestFlight succeeds — and then never appears, because TestFlight
orders by marketing version and the new build reads as older than what testers
already have. A clean upload that nobody can install is worse than a rejection.

Usage:
    latest_build_number.py <key-id> <issuer-id> <bundle-id> [marketing-version]
    latest_build_number.py <key-id> <issuer-id> <bundle-id> --check-version
"""

from __future__ import annotations

import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import jwt

API = "https://api.appstoreconnect.apple.com/v1"


def token(key_id: str, issuer_id: str) -> str:
    key_path = Path.home() / ".appstoreconnect" / "private_keys" / f"AuthKey_{key_id}.p8"
    if not key_path.exists():
        raise FileNotFoundError(key_path)
    now = int(time.time())
    return jwt.encode(
        # 20 minutes is Apple's maximum for this audience.
        {"iss": issuer_id, "iat": now, "exp": now + 20 * 60, "aud": "appstoreconnect-v1"},
        key_path.read_text(),
        algorithm="ES256",
        headers={"kid": key_id, "typ": "JWT"},
    )


def get(path: str, bearer: str, params: dict | None = None, attempts: int = 3):
    url = f"{API}/{path}"
    if params:
        url += "?" + urllib.parse.urlencode(params)
    request = urllib.request.Request(url, headers={"Authorization": f"Bearer {bearer}"})

    # Apple's endpoint intermittently drops the TLS connection ("EOF occurred in
    # violation of protocol"). Retrying clears it; without this, one blip makes
    # the caller fall back to a build number Apple will reject.
    last = None
    for attempt in range(attempts):
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                return json.load(response)
        except (urllib.error.URLError, OSError) as exc:
            last = exc
            if attempt < attempts - 1:
                time.sleep(2 * (attempt + 1))
    raise last


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__, file=sys.stderr)
        return 2
    key_id, issuer_id, bundle_id = sys.argv[1:4]
    version = sys.argv[4] if len(sys.argv) > 4 else None

    bearer = token(key_id, issuer_id)

    apps = get("apps", bearer, {"filter[bundleId]": bundle_id, "limit": 1})
    if not apps.get("data"):
        print(f"no app found for bundle id {bundle_id}", file=sys.stderr)
        return 1
    app_id = apps["data"][0]["id"]

    if version == "--check-version":
        # Every marketing version that has a build, highest first.
        builds = get(
            "builds", bearer,
            {"filter[app]": app_id, "limit": 200, "include": "preReleaseVersion"},
        )
        versions = {
            item["attributes"]["version"]
            for item in builds.get("included", [])
            if item["type"] == "preReleaseVersions"
        }
        if not versions:
            print("0.0.0")
            return 0

        def as_tuple(v: str):
            parts = []
            for chunk in v.split("."):
                try:
                    parts.append(int(chunk))
                except ValueError:
                    parts.append(0)
            return tuple(parts)

        print(max(versions, key=as_tuple))
        return 0

    params = {"filter[app]": app_id, "limit": 200, "sort": "-version"}
    # Build numbers only have to be unique within a marketing version, so a
    # 1.3.0 release may legitimately start again below 1.2.0's highest build.
    if version:
        params["filter[preReleaseVersion.version]"] = version

    builds = get("builds", bearer, params)

    # `version` on a build resource is the build number (CFBundleVersion);
    # the marketing version lives on the related preReleaseVersion.
    numbers = []
    for build in builds.get("data", []):
        raw = build["attributes"].get("version")
        try:
            numbers.append(int(raw))
        except (TypeError, ValueError):
            # Non-numeric build strings exist in the wild; they cannot take part
            # in a numeric comparison, so they are skipped rather than guessed at.
            continue

    print(max(numbers) if numbers else 0)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:  # noqa: BLE001 - reported through the exit code
        print(f"could not reach App Store Connect: {exc}", file=sys.stderr)
        sys.exit(1)
