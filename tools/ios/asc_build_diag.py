#!/usr/bin/env python3
"""Read-only ASC diagnosis for zakatcalculator builds/submission (CI only).

Prints version/build/buildUpload states and any error payloads Apple
exposes, so an Invalid Binary rejection is diagnosed from ASC data
instead of guessed. Never writes.
"""
import json
import os
import time

import jwt
import requests

APP_ID = "6839990702"
SUBMISSION_ID = "32e6f225-15ea-433f-8dd8-69caa10fa376"
BASE = "https://api.appstoreconnect.apple.com"


def token():
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900,
         "aud": "appstoreconnect-v1"},
        os.environ["ASC_KEY_P8"], algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def call(path, **params):
    r = requests.get(BASE + path, params=params, timeout=60, headers={
        "Authorization": f"Bearer {token()}"})
    print("GET", path, "->", r.status_code)
    try:
        return r.status_code, r.json()
    except ValueError:
        print(r.text[:500])
        return r.status_code, {}


def main():
    _, versions = call(f"/v1/apps/{APP_ID}/appStoreVersions",
                       **{"limit": 10, "include": "build"})
    for v in versions.get("data", []):
        print("VERSION", json.dumps(v.get("attributes", {}), default=str))
        print(" VERSION_BUILD_REL", json.dumps(
            v.get("relationships", {}).get("build", {}), default=str))
    for b in versions.get("included", []):
        print("INCLUDED_BUILD", b.get("id"),
              json.dumps(b.get("attributes", {}), default=str))

    _, builds = call("/v1/builds", **{
        "filter[app]": APP_ID, "limit": 10, "sort": "-uploadedDate",
        "include": "preReleaseVersion,buildBetaDetail"})
    for b in builds.get("data", []):
        print("BUILD", b.get("id"),
              json.dumps(b.get("attributes", {}), default=str))
    for b in builds.get("included", []):
        print("BUILD_INCLUDED", b.get("type"), b.get("id"),
              json.dumps(b.get("attributes", {}), default=str))

    _, uploads = call(f"/v1/apps/{APP_ID}/buildUploads", **{"limit": 10})
    for u in uploads.get("data", []):
        print("BUILD_UPLOAD", u.get("id"),
              json.dumps(u.get("attributes", {}), default=str))
        _, files = call(f"/v1/buildUploads/{u['id']}/buildUploadFiles",
                        **{"limit": 10})
        for f in files.get("data", []):
            print(" UPLOAD_FILE", f.get("id"),
                  json.dumps(f.get("attributes", {}), default=str)[:2000])

    _, sub = call(f"/v1/reviewSubmissions/{SUBMISSION_ID}",
                  **{"include": "items"})
    print("SUBMISSION", json.dumps(sub.get("data", {}).get("attributes", {}),
                                   default=str))
    for item in sub.get("included", []):
        print("SUBMISSION_ITEM", item.get("id"),
              json.dumps(item.get("attributes", {}), default=str),
              json.dumps(item.get("relationships", {}), default=str)[:1000])
    print("DONE diag")


if __name__ == "__main__":
    main()
