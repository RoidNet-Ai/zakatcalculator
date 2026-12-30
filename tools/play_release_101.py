#!/usr/bin/env python3
"""Google Play state / production send for zakatcalculator (CI only).

Modes:
  probe  read-only edit: tracks, listings, subscriptions, one-time products
  send   upload the AAB, put it on the production track as a completed
         release with release notes in every listing language, validate,
         commit with changesNotSentForReview=false (omitted only if Play
         refuses that flag), then read the track back in a fresh edit.

Auth from CI env only: PLAY_SA_JSON (service account), PACKAGE_NAME.
Usage: play_release_101.py probe
       play_release_101.py send --aab path --version-code 12 --version-name 1.0.1
"""
import argparse
import json
import os
import sys

import requests
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2 import service_account

PACKAGE = os.environ.get("PACKAGE_NAME", "com.roidnet.zakatcalculator")
BASE = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" + PACKAGE
UPLOAD = ("https://androidpublisher.googleapis.com/upload/androidpublisher/v3"
          "/applications/" + PACKAGE)
WHATS_NEW = json.load(open("store/whats_new_101.json"))["play"]
LOCALE_LANG = {"ar": "ar", "bn-BD": "bn", "en-US": "en", "en-GB": "en",
               "fr-FR": "fr", "id": "id", "ms": "ms", "tr-TR": "tr",
               "tr": "tr", "ur": "ur"}


def session():
    info = json.loads(os.environ["PLAY_SA_JSON"])
    creds = service_account.Credentials.from_service_account_info(
        info, scopes=["https://www.googleapis.com/auth/androidpublisher"])
    creds.refresh(GoogleRequest())
    s = requests.Session()
    s.headers["Authorization"] = "Bearer " + creds.token
    return s


def call(s, method, url, body=None, **kw):
    r = s.request(method, url, json=body, timeout=300, **kw)
    print(method, url.replace(BASE, "").replace(UPLOAD, "/upload"), "->",
          r.status_code, flush=True)
    if r.status_code >= 300:
        print("ERROR", r.text[:1500], flush=True)
    try:
        return r.status_code, (r.json() if r.content else {})
    except ValueError:
        return r.status_code, {"raw": r.text[:500]}


def money(m):
    if not m:
        return None
    return "%s %s.%09d" % (m.get("currencyCode"), m.get("units", "0"),
                           int(m.get("nanos", 0)))


def print_products(s):
    st, d = call(s, "GET", BASE + "/subscriptions", params={"pageSize": 100})
    for sub in d.get("subscriptions", []):
        print("PLAY_SUB", sub.get("productId"), flush=True)
        for bp in sub.get("basePlans", []):
            print(" BASE_PLAN", bp.get("basePlanId"), bp.get("state"),
                  json.dumps(bp.get("autoRenewingBasePlanType") or
                             bp.get("prepaidBasePlanType") or {}), flush=True)
            rc = bp.get("regionalConfigs") or []
            us = [c for c in rc if c.get("regionCode") == "US"]
            for c in us:
                print("  US", money((c.get("price") or {})),
                      "newSubscriberAvailability=",
                      c.get("newSubscriberAvailability"), flush=True)
            print("  regions=", len(rc), flush=True)
        for offer in sub.get("offers", []):
            print(" OFFER", offer.get("basePlanId"), offer.get("offerId"),
                  offer.get("state"), flush=True)
    st, d = call(s, "GET", BASE + "/oneTimeProducts",
                 params={"pageSize": 100})
    for prod in d.get("oneTimeProducts", []):
        print("PLAY_ONETIME", prod.get("productId"), flush=True)
        for po in prod.get("purchaseOptions", []):
            print(" PURCHASE_OPTION", po.get("purchaseOptionId"),
                  po.get("state"), flush=True)
            rc = po.get("regionalPricingAndAvailabilityConfigs") or []
            us = [c for c in rc if c.get("regionCode") == "US"]
            for c in us:
                print("  US", money(c.get("price")),
                      "availability=", c.get("availability"), flush=True)
            print("  regions=", len(rc), flush=True)


def print_tracks(s, edit_id):
    st, d = call(s, "GET", "%s/edits/%s/tracks" % (BASE, edit_id))
    for track in d.get("tracks", []):
        for rel in track.get("releases", []):
            notes = rel.get("releaseNotes") or []
            print("TRACK", track.get("track"), "name=", rel.get("name"),
                  "status=", rel.get("status"),
                  "versionCodes=", rel.get("versionCodes"),
                  "notes_locales=", sorted(n.get("language") for n in notes),
                  flush=True)
            for n in notes:
                print(" NOTE", n.get("language"), repr(n.get("text")), flush=True)
    return d


def listings(s, edit_id):
    st, d = call(s, "GET", "%s/edits/%s/listings" % (BASE, edit_id))
    out = []
    for listing in d.get("listings", []):
        out.append(listing.get("language"))
        print("LISTING", listing.get("language"), listing.get("title"),
              flush=True)
    return out


def probe(s):
    st, edit = call(s, "POST", BASE + "/edits", {})
    assert st < 300, "edit insert failed"
    edit_id = edit["id"]
    try:
        print_tracks(s, edit_id)
        listings(s, edit_id)
        st, d = call(s, "GET", "%s/edits/%s/bundles" % (BASE, edit_id))
        for b in d.get("bundles", []):
            print("BUNDLE", b.get("versionCode"), b.get("sha256"), flush=True)
    finally:
        call(s, "DELETE", "%s/edits/%s" % (BASE, edit_id))
    print_products(s)


def send(s, aab, version_code, version_name):
    st, edit = call(s, "POST", BASE + "/edits", {})
    assert st < 300, "edit insert failed"
    edit_id = edit["id"]
    print("EDIT", edit_id, flush=True)
    langs = listings(s, edit_id)
    assert langs, "no Play listings"
    with open(aab, "rb") as fh:
        data = fh.read()
    r = s.post("%s/edits/%s/bundles" % (UPLOAD, edit_id),
               params={"uploadType": "media"}, data=data,
               headers={"Content-Type": "application/octet-stream"},
               timeout=900)
    print("POST upload bundle ->", r.status_code, r.text[:500], flush=True)
    assert r.status_code < 300, "bundle upload failed"
    uploaded = r.json()
    print("UPLOADED_BUNDLE", uploaded.get("versionCode"), flush=True)
    assert str(uploaded.get("versionCode")) == str(version_code)
    notes = [{"language": lang,
              "text": WHATS_NEW[LOCALE_LANG.get(lang, "en")]} for lang in langs]
    track = {"track": "production", "releases": [{
        "name": version_name,
        "versionCodes": [str(version_code)],
        "status": "completed",
        "releaseNotes": notes}]}
    st, d = call(s, "PUT", "%s/edits/%s/tracks/production" % (BASE, edit_id),
                 track)
    assert st < 300, "track update failed"
    st, d = call(s, "POST", "%s/edits/%s:validate" % (BASE, edit_id), {})
    assert st < 300, "edit validate failed"
    st, d = call(s, "POST", "%s/edits/%s:commit" % (BASE, edit_id), {},
                 params={"changesNotSentForReview": "false"})
    if st >= 300:
        print("COMMIT_WITH_FLAG_FAILED retrying without the flag", flush=True)
        st, d = call(s, "POST", "%s/edits/%s:commit" % (BASE, edit_id), {})
    assert st < 300, "edit commit failed"
    print("COMMITTED", json.dumps(d)[:500], flush=True)
    # Independent read-back in a fresh edit.
    st, edit2 = call(s, "POST", BASE + "/edits", {})
    assert st < 300
    try:
        tracks = print_tracks(s, edit2["id"])
    finally:
        call(s, "DELETE", "%s/edits/%s" % (BASE, edit2["id"]))
    prod = [t for t in tracks.get("tracks", []) if t.get("track") == "production"]
    assert prod, "production track missing on read-back"
    rels = prod[0].get("releases", [])
    mine = [r for r in rels
            if str(version_code) in [str(c) for c in r.get("versionCodes", [])]]
    assert mine, "version %s not on production after commit" % version_code
    assert mine[0].get("status") == "completed", mine[0]
    note_langs = sorted(n.get("language")
                         for n in mine[0].get("releaseNotes", []))
    assert note_langs == sorted(langs), (note_langs, langs)
    print("PLAY_SEND_OK", version_name, version_code,
          "notes_locales=", note_langs, flush=True)
    print_products(s)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["probe", "send"])
    ap.add_argument("--aab")
    ap.add_argument("--version-code")
    ap.add_argument("--version-name")
    args = ap.parse_args()
    if not os.environ.get("PLAY_SA_JSON"):
        raise SystemExit("PLAY_SA_JSON secret is empty for this repo")
    s = session()
    print("PACKAGE", PACKAGE, flush=True)
    if args.mode == "probe":
        probe(s)
    else:
        assert args.aab and args.version_code and args.version_name
        send(s, args.aab, args.version_code, args.version_name)
    print("DONE", args.mode, flush=True)


if __name__ == "__main__":
    sys.exit(main())
