#!/usr/bin/env python3
"""Finish and submit zakatcalculator Apple version 1.0.1 via ASC API (CI only).

Modes:
  probe   read-only: versions, attached builds, localizations/whatsNew,
          review detail, territories, products with US prices and states
  prepare whatsNew in every locale, App Review notes, Terms/Privacy links
          in every description, releaseType AFTER_APPROVAL; read back.
          Never submits.
  submit  prepare, then one combined review submission: the version plus
          every product/group version that is not yet approved (the two
          promoted-IAP versions carrying the new unique promo images
          included). Polls until WAITING_FOR_REVIEW and reads back.
  verify  read-only independent check that 1.0.1 is WAITING_FOR_REVIEW
          with AFTER_APPROVAL, a VALID attached build and filled notes.

Auth from CI env only: ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID.
EXPECTED_BUILD (optional) pins the attached build number.
Never changes prices, availability/territories or product metadata.
"""
import json
import os
import sys
import time

import jwt
import requests

API = "https://api.appstoreconnect.apple.com"
BUNDLE = os.environ["BUNDLE_ID"]
TARGET = os.environ.get("TARGET_VERSION", "1.0.1")
EXPECTED_BUILD = os.environ.get("EXPECTED_BUILD", "")
MODE = sys.argv[1] if len(sys.argv) > 1 else "probe"
LOCALE_LANG = {"ar-SA": "ar", "en-US": "en", "en-GB": "en", "bn-BD": "bn",
               "fr-FR": "fr", "id": "id", "ms": "ms", "tr": "tr"}
WHATS_NEW = json.load(open("store/whats_new_101.json"))["apple"]
NOTES = (
    "Purpose: Zakat Calculator helps Muslim users work out zakat on cash, "
    "savings, gold, silver, shares, business stock and crops, check the nisab "
    "threshold, track their zakat date and payments, and read a short plain-language "
    "guide. Audience: adults who pay zakat, in English, Arabic, Turkish, Urdu, "
    "Indonesian, French, Malay and Bengali.\n\n"
    "Access: no account, login or demo credentials are needed. Open the app and use "
    "the calculator directly; amounts are stored on the device and the calculator "
    "works offline. Free use includes the calculators and tools, manual gold/silver "
    "price entry, and the latest 3 saved calculations.\n\n"
    "Purchases: pro_monthly and pro_yearly are auto-renewable subscriptions and "
    "pro_lifetime is a one-time purchase; all three unlock Pro (live gold/silver "
    "prices, full saved history, reminders, PDF export, and no ads). remove_ads is "
    "a one-time purchase that only removes ads. The paywall is reachable from the "
    "Pro entries in the app and from locked Pro features such as live prices and "
    "older saved history; prices are shown by the store before purchase.\n\n"
    "External services: RevenueCat for purchases, Google AdMob for ads (non-personalized, "
    "no App Tracking Transparency prompt and no tracking), Firebase for anonymous "
    "usage/crash reports, and public price endpoints only for the optional Pro live "
    "price lookup. No user-generated content and no third-party content.\n\n"
    "Regional differences: functionality is the same in all regions; only language, "
    "currency and store prices vary. The app is a calculation aid, not a fatwa or "
    "financial advice, and it says so in the app.\n\n"
    "What changed in 1.0.1: refreshed store images in every locale and size, new "
    "unique promotional images for pro_lifetime and remove_ads (not screenshots, "
    "Guideline 2.3.2), and a small navigation fix: on the home screen the Android "
    "back button now asks to press back again to exit instead of leaving at once."
)


def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now,
                       "exp": now + 900, "aud": "appstoreconnect-v1"},
                      os.environ["ASC_KEY_P8"], algorithm="ES256",
                      headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def call(method, path, body=None, quiet=False, **params):
    h = {"Authorization": "Bearer " + token()}
    if body is not None:
        h["Content-Type"] = "application/json"
    r = requests.request(method, API + path, headers=h, params=params or None,
                         json=body, timeout=180)
    d = r.json() if r.content else {}
    if not quiet or r.status_code >= 300:
        print(method, path, "->", r.status_code, flush=True)
    if r.status_code >= 300:
        print("ERROR", json.dumps(d)[:1500], flush=True)
    return r.status_code, d


def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            st, d = call("GET", url, quiet=True, **params)
            first = False
            if st >= 300:
                return out
        else:
            d = requests.get(url, headers={"Authorization": "Bearer " + token()},
                             timeout=180).json()
        out += d.get("data", []) or []
        url = (d.get("links") or {}).get("next")
    return out


def rel_ids(item):
    out = {}
    for name, rel in (item.get("relationships") or {}).items():
        dd = (rel or {}).get("data")
        if isinstance(dd, dict):
            out[name] = dd.get("id")
        elif isinstance(dd, list):
            out[name] = [x.get("id") for x in dd]
    return out


def load():
    apps = getall("/v1/apps", **{"filter[bundleId]": BUNDLE, "limit": 5})
    assert len(apps) == 1, "expected one app for %s" % BUNDLE
    app = apps[0]
    assert app["attributes"].get("bundleId") == BUNDLE
    print("APP", app["id"], app["attributes"].get("name"), BUNDLE, flush=True)
    vers = getall("/v1/apps/%s/appStoreVersions" % app["id"],
                  **{"filter[platform]": "IOS", "limit": 50})
    target = None
    for v in vers:
        a = v["attributes"]
        st, bd = call("GET", "/v1/appStoreVersions/%s/build" % v["id"], quiet=True)
        build = (bd.get("data") or {})
        ba = build.get("attributes") or {}
        print("VERSION", a.get("versionString"), a.get("appStoreState"),
              "releaseType=", a.get("releaseType"), "id=", v["id"],
              "build=", ba.get("version"), ba.get("processingState"),
              "buildId=", build.get("id"), flush=True)
        if a.get("versionString") == TARGET:
            target = (v, build)
    assert target, "target version %s not found" % TARGET
    return app, vers, target[0], target[1]


def localizations(ver_id):
    return getall("/v1/appStoreVersions/%s/appStoreVersionLocalizations" % ver_id,
                  limit=50)


def print_localizations(ver):
    for loc in localizations(ver["id"]):
        a = loc["attributes"]
        desc = a.get("description") or ""
        print("LOCALIZATION", a.get("locale"), "name=", a.get("name"),
              "whatsNew=", repr(a.get("whatsNew")),
              "terms_link=", "roidnet.com/links/app-terms" in desc,
              "privacy_link=", "roidnet.com/links/app-privacy" in desc,
              "desc_len=", len(desc), flush=True)


def review_detail(ver):
    st, rd = call("GET", "/v1/appStoreVersions/%s/appStoreReviewDetail" % ver["id"],
                  quiet=True)
    data = rd.get("data") or {}
    a = data.get("attributes") or {}
    print("REVIEW_DETAIL", st, "id=", data.get("id"),
          "notes_len=", len(a.get("notes") or ""),
          "contact=", a.get("contactFirstName"), a.get("contactLastName"),
          "phone_set=", bool(a.get("contactPhone")),
          "email_set=", bool(a.get("contactEmail")), flush=True)
    return data


def territories(app):
    st, av = call("GET", "/v1/apps/%s/appAvailabilityV2" % app["id"], quiet=True,
                  include="territoryAvailabilities",
                  **{"limit[territoryAvailabilities]": 50})
    data = av.get("data") or {}
    print("AVAILABILITY_V2", st, json.dumps(data.get("attributes") or {}),
          flush=True)
    terr = [x for x in av.get("included", [])
            if x.get("type") == "territoryAvailabilities"]
    seen = {x["id"] for x in terr}
    url = (av.get("links") or {}).get("next")
    while url:
        d = requests.get(url, headers={"Authorization": "Bearer " + token()},
                         timeout=180).json()
        for x in d.get("included", []):
            if x.get("type") == "territoryAvailabilities" and x["id"] not in seen:
                seen.add(x["id"])
                terr.append(x)
        url = (d.get("links") or {}).get("next")
    if data.get("id"):
        for ver_api in ("v1", "v2"):
            rows = getall("/%s/appAvailabilities/%s/territoryAvailabilities"
                          % (ver_api, data["id"]), limit=200)
            if rows:
                terr = rows
                print("TERRITORY_ENDPOINT", ver_api, len(rows), flush=True)
                break
    avail = [t for t in terr if (t.get("attributes") or {}).get("available")]
    unavailable = [t["id"] for t in terr
                   if not (t.get("attributes") or {}).get("available")]
    print("TERRITORIES total=", len(terr), "available=", len(avail),
          "unavailable=", unavailable, flush=True)
    return len(terr), len(avail)


def us_price_iap(iap_id):
    st, d = call("GET", "/v2/inAppPurchases/%s/iapPriceSchedule" % iap_id,
                 quiet=True)
    sched = (d.get("data") or {}).get("id")
    if not sched:
        return None
    st, d = call("GET", "/v1/inAppPurchasePriceSchedules/%s/manualPrices" % sched,
                 quiet=True, limit=200,
                 include="inAppPurchasePricePoint,territory")
    inc = {x["id"]: x for x in d.get("included", [])}
    for price in d.get("data", []):
        rel = rel_ids(price)
        terr = inc.get(rel.get("territory") or "", {})
        if (terr.get("attributes") or {}).get("currency") == "USD" or \
                rel.get("territory") == "USA":
            point = inc.get(rel.get("inAppPurchasePricePoint") or "", {})
            return (point.get("attributes") or {}).get("customerPrice")
    return None


def us_price_sub(sub_id):
    st, d = call("GET", "/v1/subscriptions/%s/prices" % sub_id, quiet=True,
                 limit=200, include="subscriptionPricePoint,territory")
    inc = {x["id"]: x for x in d.get("included", [])}
    for price in d.get("data", []):
        rel = rel_ids(price)
        if rel.get("territory") == "USA":
            point = inc.get(rel.get("subscriptionPricePoint") or "", {})
            return (point.get("attributes") or {}).get("customerPrice")
    return None


def products(app):
    """Return submission candidates: (rel, type, id, label, state)."""
    items = []
    for iap in getall("/v1/apps/%s/inAppPurchasesV2" % app["id"], limit=200):
        pid = iap["attributes"].get("productId")
        try:
            price = us_price_iap(iap["id"])
        except Exception as e:  # noqa: BLE001
            price = "ERR %s" % e
        print("IAP", pid, "state=", iap["attributes"].get("state"),
              "type=", iap["attributes"].get("inAppPurchaseType"),
              "id=", iap["id"], "us_price=", price, flush=True)
        for iv in getall("/v2/inAppPurchases/%s/versions" % iap["id"], limit=50):
            state = iv["attributes"].get("state")
            print(" IAPVERSION", iv["id"], state, flush=True)
            items.append(("inAppPurchaseVersion", "inAppPurchaseVersions",
                          iv["id"], pid, state))
        for img in getall("/v2/inAppPurchases/%s/images" % iap["id"], limit=50):
            print(" IAPIMAGE", img["id"], img["attributes"].get("fileName"),
                  img["attributes"].get("state"), flush=True)
    for g in getall("/v1/apps/%s/subscriptionGroups" % app["id"], limit=50):
        print("SUB_GROUP", g["id"], g["attributes"].get("referenceName"),
              flush=True)
        for gv in getall("/v1/subscriptionGroups/%s/versions" % g["id"], limit=50):
            state = gv["attributes"].get("state")
            print(" GROUPVERSION", gv["id"], state, flush=True)
            items.append(("subscriptionGroupVersion", "subscriptionGroupVersions",
                          gv["id"], "subscription group", state))
        for sub in getall("/v1/subscriptionGroups/%s/subscriptions" % g["id"],
                          limit=200):
            pid = sub["attributes"].get("productId")
            try:
                price = us_price_sub(sub["id"])
            except Exception as e:  # noqa: BLE001
                price = "ERR %s" % e
            print("SUB", pid, "state=", sub["attributes"].get("state"),
                  "period=", sub["attributes"].get("subscriptionPeriod"),
                  "id=", sub["id"], "us_price=", price, flush=True)
            for sv in getall("/v1/subscriptions/%s/versions" % sub["id"], limit=50):
                state = sv["attributes"].get("state")
                print(" SUBVERSION", sv["id"], state, flush=True)
                items.append(("subscriptionVersion", "subscriptionVersions",
                              sv["id"], pid, state))
    return items


def submissions(app):
    subs = getall("/v1/apps/%s/reviewSubmissions" % app["id"],
                  **{"filter[platform]": "IOS", "limit": 50})
    for rs in subs:
        print("REVIEW_SUBMISSION", rs["id"],
              json.dumps(rs.get("attributes") or {}), flush=True)
        for it in getall("/v1/reviewSubmissions/%s/items" % rs["id"], limit=50):
            print(" REVIEW_ITEM", it["id"],
                  json.dumps(it.get("attributes") or {}), rel_ids(it),
                  flush=True)
    return subs


def prepare(app, ver, build):
    state = ver["attributes"].get("appStoreState")
    assert state in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED"), "version state is %s" % state
    ba = (build or {}).get("attributes") or {}
    assert ba.get("processingState") == "VALID", \
        "attached build not VALID: %s" % ba
    if EXPECTED_BUILD:
        assert str(ba.get("version")) == EXPECTED_BUILD, \
            "attached build %s != expected %s" % (ba.get("version"), EXPECTED_BUILD)
    if ver["attributes"].get("releaseType") != "AFTER_APPROVAL":
        st, _ = call("PATCH", "/v1/appStoreVersions/%s" % ver["id"], {"data": {
            "type": "appStoreVersions", "id": ver["id"],
            "attributes": {"releaseType": "AFTER_APPROVAL"}}})
        print("RELEASE_TYPE_AFTER_APPROVAL", st, flush=True)
        assert st < 300
    footer = ("\n\nTerms of Use (EULA): https://roidnet.com/links/app-terms.html"
              "\nPrivacy Policy: https://roidnet.com/links/app-privacy.html")
    for loc in localizations(ver["id"]):
        a = loc["attributes"]
        locale = a.get("locale")
        lang = LOCALE_LANG.get(locale, "en")
        attrs = {"whatsNew": WHATS_NEW[lang]}
        desc = a.get("description") or ""
        if "roidnet.com/links/app-terms" not in desc or \
                "roidnet.com/links/app-privacy" not in desc:
            attrs["description"] = desc.rstrip() + footer
        st, _ = call("PATCH", "/v1/appStoreVersionLocalizations/%s" % loc["id"],
                     {"data": {"type": "appStoreVersionLocalizations",
                               "id": loc["id"], "attributes": attrs}})
        print("LOCALIZATION_PATCH", locale, st, "whatsNew_len=",
              len(attrs["whatsNew"]), flush=True)
        assert st < 300
    rd = review_detail(ver)
    assert rd.get("id"), "review detail missing"
    st, _ = call("PATCH", "/v1/appStoreReviewDetails/%s" % rd["id"],
                 {"data": {"type": "appStoreReviewDetails", "id": rd["id"],
                           "attributes": {"notes": NOTES}}})
    print("REVIEW_NOTES_PATCH", st, "len=", len(NOTES), flush=True)
    assert st < 300
    # Independent read-back.
    print_localizations(ver)
    rd2 = review_detail(ver)
    got = (rd2.get("attributes") or {}).get("notes") or ""
    print("REVIEW_NOTES_READBACK match=", got == NOTES, "len=", len(got),
          flush=True)
    assert got == NOTES
    for loc in localizations(ver["id"]):
        a = loc["attributes"]
        assert (a.get("whatsNew") or "").strip(), \
            "whatsNew empty for %s" % a.get("locale")


def submit(app, ver, build, items):
    subs = submissions(app)
    for rs in subs:
        if (rs.get("attributes") or {}).get("state") in ("UNRESOLVED_ISSUES", "WAITING_FOR_REVIEW"):
            st, _ = call("PATCH", "/v1/reviewSubmissions/%s" % rs["id"], {"data": {
                "type": "reviewSubmissions", "id": rs["id"],
                "attributes": {"canceled": True}}})
            print("CANCEL_UNRESOLVED", rs["id"], st, flush=True)
            assert st < 300
            for _ in range(60):
                st, d = call("GET", "/v1/reviewSubmissions/%s" % rs["id"],
                             quiet=True)
                state = ((d.get("data") or {}).get("attributes") or {}).get("state")
                print("CANCEL_STATE", rs["id"], state, flush=True)
                if state == "COMPLETE":
                    break
                time.sleep(10)
            else:
                raise SystemExit("canceled submission did not reach COMPLETE")
    # Reload after cancelling: version/items states change on cancel.
    app, _vers, ver, build = load()
    items = products(app)
    prepare(app, ver, build)
    rs_id = None
    fresh = getall("/v1/apps/%s/reviewSubmissions" % app["id"],
                   **{"filter[platform]": "IOS", "limit": 50})
    for rs in fresh:
        if (rs.get("attributes") or {}).get("state") == "READY_FOR_REVIEW":
            rs_id = rs["id"]
            print("REUSE_SUBMISSION", rs_id, flush=True)
            break
    if not rs_id:
        st, d = call("POST", "/v1/reviewSubmissions", {"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": app["id"]}}}}})
        assert st < 300, "create submission failed"
        rs_id = d["data"]["id"]
        print("CREATED_SUBMISSION", rs_id, d["data"].get("attributes"), flush=True)
    existing = set()
    for it in getall("/v1/reviewSubmissions/%s/items" % rs_id, limit=50):
        for v in rel_ids(it).values():
            existing.update(v if isinstance(v, list) else [v])
    wanted = [("appStoreVersion", "appStoreVersions", ver["id"],
               "version " + TARGET, ver["attributes"].get("appStoreState"))]
    for rel, typ, rid, label, state in items:
        if state in ("PREPARE_FOR_SUBMISSION", "READY_TO_SUBMIT",
                     "DEVELOPER_ACTION_NEEDED", "REJECTED",
                     "READY_FOR_REVIEW", "DEVELOPER_REJECTED"):
            wanted.append((rel, typ, rid, label, state))
        else:
            print("SKIP_APPROVED_ITEM", rel, label, rid, state, flush=True)
    failed = 0
    for rel, typ, rid, label, state in wanted:
        if rid in existing:
            print("ADD_ITEM_ALREADY", rel, label, rid, flush=True)
            continue
        st, _ = call("POST", "/v1/reviewSubmissionItems", {"data": {
            "type": "reviewSubmissionItems",
            "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions",
                                              "id": rs_id}},
                rel: {"data": {"type": typ, "id": rid}}}}})
        print("ADD_ITEM", rel, label, rid, state, st, flush=True)
        failed += 1 if st >= 300 else 0
    assert not failed, "%d items failed to add" % failed
    st, d = call("PATCH", "/v1/reviewSubmissions/%s" % rs_id, {"data": {
        "type": "reviewSubmissions", "id": rs_id,
        "attributes": {"submitted": True}}})
    print("SUBMIT_PATCH", st, ((d.get("data") or {}).get("attributes") or {}),
          flush=True)
    assert st < 300, "submit failed"
    for _ in range(30):
        st, d = call("GET", "/v1/reviewSubmissions/%s" % rs_id, quiet=True)
        attrs = ((d.get("data") or {}).get("attributes") or {})
        print("FINAL_SUBMISSION", rs_id, json.dumps(attrs), flush=True)
        if attrs.get("state") in ("WAITING_FOR_REVIEW", "IN_REVIEW"):
            break
        time.sleep(10)
    else:
        raise SystemExit("submission did not reach WAITING_FOR_REVIEW")
    print("SUBMISSION_ID", rs_id, flush=True)


def verify(app, ver, build):
    a = ver["attributes"]
    ba = (build or {}).get("attributes") or {}
    print("VERIFY", TARGET, a.get("appStoreState"),
          "releaseType=", a.get("releaseType"),
          "build=", ba.get("version"), ba.get("processingState"), flush=True)
    assert a.get("appStoreState") in ("WAITING_FOR_REVIEW", "IN_REVIEW"), \
        "version not waiting: %s" % a.get("appStoreState")
    assert a.get("releaseType") == "AFTER_APPROVAL"
    assert ba.get("processingState") == "VALID"
    if EXPECTED_BUILD:
        assert str(ba.get("version")) == EXPECTED_BUILD
    print_localizations(ver)
    rd = review_detail(ver)
    assert len((rd.get("attributes") or {}).get("notes") or "") > 500
    territories(app)
    products(app)
    submissions(app)
    print("VERIFY_OK", TARGET, flush=True)


def main():
    app, _vers, ver, build = load()
    if MODE == "probe":
        print_localizations(ver)
        review_detail(ver)
        territories(app)
        products(app)
        submissions(app)
    elif MODE == "prepare":
        prepare(app, ver, build)
    elif MODE == "submit":
        items = products(app)
        submit(app, ver, build, items)
        app2, _v2, ver2, build2 = load()
        verify(app2, ver2, build2)
    elif MODE == "verify":
        verify(app, ver, build)
    else:
        raise SystemExit("unknown mode " + MODE)
    print("DONE", MODE, flush=True)


if __name__ == "__main__":
    main()
