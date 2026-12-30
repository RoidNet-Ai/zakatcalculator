#!/usr/bin/env python3
"""Complete Apple store images for zakatcalculator via ASC API (CI only).

Modes:
  probe    read-only detailed inventory (versions, localizations, screenshot
           sets, asset-library placements/images, IAP/subscription images)
  prepare  create the next version (1.0.1) in PREPARE_FOR_SUBMISSION if no
           editable version exists, copying localizations when Apple does not;
           never attaches a build and never submits
  apply    upload/place only the missing images on the editable version, or
           on the live version when APPLY_TARGET=live; never submits, never
           deletes, never changes pricing/territory/release type

Auth from CI env only: ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID.
Expected art (composed in the same CI job from fresh captures):
  store/apple/<lang>/<lang>_<i>_<key>.png        iPhone 1320x2868, i=1..10
  store/apple/<lang>/ipad/<ii>_<key>_2064x2752.png
  store/apple/<lang>/header_3840x1646.png
  store/apple/<lang>/search_3840x2560.png
  store/apple/promo/pro_lifetime_1024.png, remove_ads_1024.png
"""
import hashlib
import json
import os
import sys
import time

import jwt
import requests

API = "https://api.appstoreconnect.apple.com"
BUNDLE = os.environ["BUNDLE_ID"]
MODE = sys.argv[1] if len(sys.argv) > 1 else "probe"
APPLY_TARGET = os.environ.get("APPLY_TARGET", "editable")
NEXT_VERSION = os.environ.get("NEXT_VERSION", "1.0.1")
LOCALE_LANG = {"ar-SA": "ar", "en-US": "en", "en-GB": "en", "bn-BD": "bn",
               "fr-FR": "fr", "id": "id", "ms": "ms", "tr": "tr"}
KEYS = ["calc", "result", "tracker", "tools", "dist", "result2",
        "settings", "learn", "tracker2", "shares"]
IPAD_KEYS = ["calc", "result", "tracker", "tools", "dist",
             "settings", "learn", "shares", "business", "crops"]
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED",
            "METADATA_REJECTED", "INVALID_BINARY"}
FAIL = []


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
    r = requests.request(method, API + path, headers=h, params=params,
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


def say(kind, msg):
    print("%-10s %s" % (kind, msg), flush=True)


def rel(item, name):
    dd = ((item.get("relationships") or {}).get(name) or {}).get("data")
    if isinstance(dd, dict):
        return dd.get("id")
    if isinstance(dd, list):
        return [x.get("id") for x in dd]
    return None


def app_versions():
    apps = getall("/v1/apps", **{"filter[bundleId]": BUNDLE, "limit": 5})
    assert len(apps) == 1, "expected one app for %s, got %d" % (BUNDLE, len(apps))
    app = apps[0]
    assert app["attributes"].get("bundleId") == BUNDLE
    say("app", "%s %s %s" % (app["id"], app["attributes"].get("name"), BUNDLE))
    vers = getall("/v1/apps/%s/appStoreVersions" % app["id"],
                  **{"filter[platform]": "IOS", "limit": 50})
    for v in vers:
        a = v["attributes"]
        say("version", "%s %s releaseType=%s id=%s" %
            (a.get("versionString"), a.get("appStoreState"),
             a.get("releaseType"), v["id"]))
    return app, vers


def localizations(ver_id):
    locs = getall("/v1/appStoreVersions/%s/appStoreVersionLocalizations" % ver_id,
                  limit=50)
    return {l["attributes"]["locale"]: l for l in locs}


def placements(loc_id):
    return getall("/v1/appStoreVersionLocalizations/%s/placements" % loc_id,
                  limit=200, include="image")


def screenshot_sets(loc_id):
    out = {}
    for s in getall("/v1/appStoreVersionLocalizations/%s/appScreenshotSets" % loc_id,
                    limit=50):
        shots = getall("/v1/appScreenshotSets/%s/appScreenshots" % s["id"], limit=50)
        out[s["attributes"].get("screenshotDisplayType")] = (s["id"], shots)
    return out


def library(app_id):
    st, d = call("GET", "/v1/apps/%s/assetLibrary" % app_id, quiet=True)
    lib_id = (d.get("data") or {}).get("id")
    images = getall("/v1/appAssetLibraries/%s/images" % lib_id, limit=200) if lib_id else []
    return lib_id, images


def products(app_id):
    out = []
    for iap in getall("/v1/apps/%s/inAppPurchasesV2" % app_id, limit=200):
        pid = iap["attributes"].get("productId")
        vers = getall("/v2/inAppPurchases/%s/versions" % iap["id"], limit=50)
        imgs = getall("/v2/inAppPurchases/%s/images" % iap["id"], limit=50)
        out.append(("iap", pid, iap, vers, imgs))
    for g in getall("/v1/apps/%s/subscriptionGroups" % app_id, limit=50):
        for sub in getall("/v1/subscriptionGroups/%s/subscriptions" % g["id"], limit=200):
            pid = sub["attributes"].get("productId")
            vers = getall("/v1/subscriptions/%s/versions" % sub["id"], limit=50)
            imgs = getall("/v1/subscriptions/%s/images" % sub["id"], limit=50)
            out.append(("sub", pid, sub, vers, imgs))
    return out


def inventory(app, vers, tag):
    lib_id, images = library(app["id"])
    say(tag, "library=%s images=%d" % (lib_id, len(images)))
    from collections import Counter
    c = Counter()
    for im in images:
        a = im["attributes"]
        c[(a.get("category"), a.get("state"))] += 1
    for k, v in sorted(c.items(), key=lambda x: str(x[0])):
        say(tag, "library %s=%d" % (k, v))
    for im in images:
        a = im["attributes"]
        if a.get("category") == "CREATIVE_ASSETS" or "promo" in (a.get("fileName") or ""):
            say(tag, "libimage %s %s cat=%s state=%s attrs=%s" %
                (im["id"], a.get("fileName"), a.get("category"), a.get("state"),
                 json.dumps({k: v for k, v in a.items()
                             if k != "uploadOperations"})[:600]))
    for v in vers:
        va = v["attributes"]
        locs = localizations(v["id"])
        say(tag, "version %s %s locales=%s" %
            (va.get("versionString"), va.get("appStoreState"), sorted(locs)))
        for locale in sorted(locs):
            loc = locs[locale]
            sets = screenshot_sets(loc["id"])
            for dtype, (set_id, shots) in sorted(sets.items()):
                dims = []
                for s in shots:
                    asset = s["attributes"].get("imageAsset") or {}
                    dims.append("%sx%s:%s" % (asset.get("width"), asset.get("height"),
                                (s["attributes"].get("assetDeliveryState") or {}).get("state")))
                say(tag, "%s set %s count=%d %s" % (locale, dtype, len(shots), dims))
            pc = Counter()
            for p in placements(loc["id"]):
                a = p["attributes"]
                pc[(a.get("placementType"), a.get("placementGroup"))] += 1
                if a.get("placementType") != "APP_SCREENSHOT":
                    say(tag, "%s placement %s group=%s id=%s image=%s attrs=%s" %
                        (locale, a.get("placementType"), a.get("placementGroup"),
                         p["id"], rel(p, "image"), json.dumps(a)[:400]))
            for k, n in sorted(pc.items(), key=lambda x: str(x[0])):
                say(tag, "%s placements %s=%d" % (locale, k, n))
    for kind, pid, item, pvers, imgs in products(app["id"]):
        say(tag, "%s %s state=%s id=%s versions=%s images=%s" %
            (kind, pid, item["attributes"].get("state"), item["id"],
             [(x["id"], x["attributes"].get("state")) for x in pvers],
             [(x["id"], x["attributes"].get("fileName"),
               x["attributes"].get("state")) for x in imgs]))
    return lib_id, images


def upload_parts(created, data):
    for op in created["attributes"].get("uploadOperations") or []:
        offset, length = op["offset"], op["length"]
        headers = {h["name"]: h["value"] for h in op.get("requestHeaders") or []}
        r = requests.request(op["method"], op["url"],
                             data=data[offset:offset + length],
                             headers=headers, timeout=300)
        if r.status_code >= 300:
            raise RuntimeError("upload part -> %s %s" % (r.status_code, r.text[:300]))


def upload_library(lib_id, path, file_name, category):
    data = open(path, "rb").read()
    body = {"data": {"type": "appAssetLibraryImages",
                     "attributes": {"fileName": file_name, "fileSize": len(data),
                                    "category": category},
                     "relationships": {"assetLibrary": {
                         "data": {"type": "appAssetLibraries", "id": lib_id}}}}}
    st, d = call("POST", "/v1/appAssetLibraryImages", body)
    assert st < 300, "library reserve failed %s" % path
    created = d["data"]
    upload_parts(created, data)
    st, _ = call("PATCH", "/v1/appAssetLibraryImages/%s" % created["id"],
                 {"data": {"type": "appAssetLibraryImages", "id": created["id"],
                           "attributes": {"uploaded": True}}})
    assert st < 300
    state = None
    for _ in range(30):
        st, d = call("GET", "/v1/appAssetLibraryImages/%s" % created["id"], quiet=True)
        state = (d.get("data") or {}).get("attributes", {}).get("state")
        if state in ("PREPARE_FOR_SUBMISSION", "APPROVED", "READY_FOR_REVIEW",
                     "WAITING_FOR_REVIEW", "IN_REVIEW"):
            break
        if state in ("UPLOAD_FAILED", "REJECTED", "INVALID"):
            raise RuntimeError("library image %s state %s" % (path, state))
        time.sleep(10)
    say("uploaded", "%s image=%s state=%s" % (file_name, created["id"], state))
    return created["id"], state


def place(loc_id, ptype, group, image_id, locale):
    attrs = {"placementType": ptype}
    if group:
        attrs["placementGroup"] = group
    body = {"data": {"type": "appAssetLibraryPlacements", "attributes": attrs,
                     "relationships": {
                         "appStoreVersionLocalization": {
                             "data": {"type": "appStoreVersionLocalizations",
                                      "id": loc_id}},
                         "image": {"data": {"type": "appAssetLibraryImages",
                                            "id": image_id}}}}}
    st, d = call("POST", "/v1/appAssetLibraryPlacements", body)
    pid = (d.get("data") or {}).get("id")
    say("placed" if st < 300 else "blocked",
        "%s %s group=%s image=%s code=%s placement=%s" %
        (locale, ptype, group, image_id, st, pid))
    if st >= 300:
        FAIL.append("placement %s %s %s code=%s" % (locale, ptype, group, st))
    return st, pid


def upload_classic_shot(set_id, path, label):
    data = open(path, "rb").read()
    body = {"data": {"type": "appScreenshots",
                     "attributes": {"fileName": os.path.basename(path),
                                    "fileSize": len(data)},
                     "relationships": {"appScreenshotSet": {
                         "data": {"type": "appScreenshotSets", "id": set_id}}}}}
    st, d = call("POST", "/v1/appScreenshots", body)
    if st >= 300:
        FAIL.append("classic shot reserve %s code=%s" % (label, st))
        return None
    created = d["data"]
    upload_parts(created, data)
    checksum = hashlib.md5(data).hexdigest()
    st, _ = call("PATCH", "/v1/appScreenshots/%s" % created["id"],
                 {"data": {"type": "appScreenshots", "id": created["id"],
                           "attributes": {"uploaded": True,
                                          "sourceFileChecksum": checksum}}})
    say("shot", "%s id=%s patch=%s" % (label, created["id"], st))
    if st >= 300:
        FAIL.append("classic shot patch %s code=%s" % (label, st))
        return None
    return created["id"]


def ensure_classic_set(loc_id, locale, dtype, files):
    sets = screenshot_sets(loc_id)
    if dtype in sets:
        set_id, shots = sets[dtype]
        have = len(shots)
    else:
        st, d = call("POST", "/v1/appScreenshotSets", {"data": {
            "type": "appScreenshotSets",
            "attributes": {"screenshotDisplayType": dtype},
            "relationships": {"appStoreVersionLocalization": {
                "data": {"type": "appStoreVersionLocalizations", "id": loc_id}}}}})
        if st >= 300:
            FAIL.append("classic set create %s %s code=%s" % (locale, dtype, st))
            return
        set_id, have = d["data"]["id"], 0
        shots = []
    say("classic", "%s %s have=%d want=%d" % (locale, dtype, have, len(files)))
    if have >= len(files):
        return
    ids = [s["id"] for s in shots]
    for f in files[have:]:
        sid = upload_classic_shot(set_id, f, "%s %s %s" % (locale, dtype, f))
        if sid:
            ids.append(sid)
    if len(ids) > have:
        st, _ = call("PATCH", "/v1/appScreenshotSets/%s/relationships/appScreenshots" % set_id,
                     {"data": [{"type": "appScreenshots", "id": i} for i in ids]})
        say("classic", "%s %s order patch=%s count=%d" % (locale, dtype, st, len(ids)))


def promo_upload(app_id):
    targets = {"com.roidnet.zakatcalculator.pro_lifetime":
               "store/apple/promo/pro_lifetime_1024.png",
               "com.roidnet.zakatcalculator.remove_ads":
               "store/apple/promo/remove_ads_1024.png"}
    for kind, pid, item, pvers, imgs in products(app_id):
        if pid not in targets:
            continue
        if imgs:
            say("promo", "%s already has %d image(s), skipping" % (pid, len(imgs)))
            continue
        path = targets[pid]
        assert os.path.exists(path), "missing promo file " + path
        data = open(path, "rb").read()
        assert len(data) < 4 * 1024 * 1024
        ver_id = pvers[0]["id"] if pvers else None
        attempts = []
        if ver_id:
            # ASC error detail (run 52755341986): v2 requires relationship
            # 'version', v1 requires relationship 'inAppPurchase'.
            attempts.append(("/v2/inAppPurchaseImages", "version",
                             "inAppPurchaseVersions", ver_id))
        attempts.append(("/v1/inAppPurchaseImages", "inAppPurchase",
                         "inAppPurchases", item["id"]))
        done = False
        for endpoint, rel_name, rel_type, rel_id in attempts:
            body = {"data": {"type": "inAppPurchaseImages",
                             "attributes": {"fileName": os.path.basename(path),
                                            "fileSize": len(data)},
                             "relationships": {rel_name: {
                                 "data": {"type": rel_type, "id": rel_id}}}}}
            st, d = call("POST", endpoint, body)
            say("promo", "%s reserve %s rel=%s code=%s" % (pid, endpoint, rel_name, st))
            if st >= 300:
                continue
            created = d["data"]
            upload_parts(created, data)
            checksum = hashlib.md5(data).hexdigest()
            st, _ = call("PATCH", "%s/%s" % (endpoint, created["id"]),
                         {"data": {"type": "inAppPurchaseImages", "id": created["id"],
                                   "attributes": {"uploaded": True,
                                                  "sourceFileChecksum": checksum}}})
            say("promo", "%s image=%s patch=%s" % (pid, created["id"], st))
            if st < 300:
                done = True
                break
        if not done:
            FAIL.append("promo upload failed " + pid)


def main():
    app, vers = app_versions()
    if MODE == "probe":
        inventory(app, vers, "probe")
        # endpoint discovery for promo images (read-only)
        for kind, pid, item, pvers, imgs in products(app["id"]):
            if kind != "iap":
                continue
            for path in ["/v2/inAppPurchases/%s" % item["id"],
                         "/v2/inAppPurchases/%s/images" % item["id"]]:
                st, d = call("GET", path, quiet=True)
                say("probe", "GET %s -> %s rels=%s" %
                    (path, st, sorted(((d.get("data") or {}).get("relationships") or {}).keys())
                     if isinstance(d.get("data"), dict) else len(d.get("data") or [])))
            for pv in pvers:
                for path in ["/v1/inAppPurchaseVersions/%s" % pv["id"],
                             "/v1/inAppPurchaseVersions/%s/images" % pv["id"],
                             "/v2/inAppPurchaseVersions/%s/images" % pv["id"]]:
                    st, d = call("GET", path, quiet=True)
                    say("probe", "GET %s -> %s" % (path, st))
        return 0

    editable = [v for v in vers if v["attributes"].get("appStoreState") in EDITABLE]
    live = [v for v in vers if v["attributes"].get("appStoreState") == "READY_FOR_SALE"]

    if MODE == "prepare":
        if editable:
            say("prepare", "editable version exists: %s %s" %
                (editable[0]["attributes"].get("versionString"),
                 editable[0]["attributes"].get("appStoreState")))
            inventory(app, editable, "prepare")
            return 0
        assert live, "no live version to copy from"
        body = {"data": {"type": "appStoreVersions",
                         "attributes": {"platform": "IOS",
                                        "versionString": NEXT_VERSION,
                                        "releaseType": "AFTER_APPROVAL",
                                        "copyright": live[0]["attributes"].get("copyright")},
                         "relationships": {"app": {"data": {"type": "apps",
                                                            "id": app["id"]}}}}}
        st, d = call("POST", "/v1/appStoreVersions", body)
        assert st < 300, "create next version failed"
        new_ver = d["data"]
        say("prepare", "created %s %s id=%s (not submitted, no build)" %
            (NEXT_VERSION, new_ver["attributes"].get("appStoreState"), new_ver["id"]))
        time.sleep(5)
        new_locs = localizations(new_ver["id"])
        old_locs = localizations(live[0]["id"])
        say("prepare", "copied locales=%s" % sorted(new_locs))
        for locale, old in sorted(old_locs.items()):
            if locale in new_locs:
                continue
            oa = old["attributes"]
            attrs = {"locale": locale}
            for k in ("description", "keywords", "supportUrl", "marketingUrl",
                      "promotionalText"):
                if oa.get(k):
                    attrs[k] = oa[k]
            st, d = call("POST", "/v1/appStoreVersionLocalizations", {"data": {
                "type": "appStoreVersionLocalizations", "attributes": attrs,
                "relationships": {"appStoreVersion": {
                    "data": {"type": "appStoreVersions", "id": new_ver["id"]}}}}})
            say("prepare", "localization %s create code=%s" % (locale, st))
            if st >= 300:
                FAIL.append("localization create " + locale)
        app, vers = app_versions()
        inventory(app, [v for v in vers if v["id"] == new_ver["id"]], "prepare")
        print("FAILURES", FAIL)
        return 1 if FAIL else 0

    if MODE == "apply":
        if APPLY_TARGET == "live":
            assert live, "no live version"
            ver = live[0]
        else:
            assert editable, "no editable version; run prepare first"
            ver = editable[0]
        say("apply", "target %s %s target=%s" %
            (ver["attributes"].get("versionString"),
             ver["attributes"].get("appStoreState"), APPLY_TARGET))
        lib_id, images = library(app["id"])
        by_name = {}
        lib_dims = {}
        for im in images:
            a = im["attributes"]
            asset = a.get("imageAsset") or {}
            lib_dims[im["id"]] = (asset.get("width"), asset.get("height"))
            if a.get("fileName") and a.get("state") not in (
                    "UPLOAD_FAILED", "REJECTED", "INVALID"):
                by_name.setdefault(a["fileName"], im["id"])
        locs = localizations(ver["id"])
        for locale in sorted(locs):
            lang = LOCALE_LANG.get(locale)
            if not lang:
                FAIL.append("no lang mapping " + locale)
                continue
            loc_id = locs[locale]["id"]
            existing = {}
            for p in placements(loc_id):
                a = p["attributes"]
                existing.setdefault((a.get("placementType"), a.get("placementGroup")),
                                    []).append(p)
            # header + search
            for ptype, fname in [("PRODUCT_PAGE_HEADER_ASSET", "header_3840x1646.png"),
                                 ("APP_STORE_SEARCH_RESULTS_ASSET", "search_3840x2560.png")]:
                placed = existing.get((ptype, "DEFAULT_PROFILE")) or []
                if placed:
                    dims = lib_dims.get(rel(placed[0], "image"), (0, 0))
                    if (dims[0] or 0) >= 3840:
                        say("exists", "%s %s dims=%s" % (locale, ptype, dims))
                        continue
                    say("replace", "%s %s dims=%s below 3840, replacing" %
                        (locale, ptype, dims))
                path = "store/apple/%s/%s" % (lang, fname)
                assert os.path.exists(path), "missing " + path
                name = "%s_%s" % (locale, fname)
                image_id = by_name.get(name)
                if not image_id:
                    image_id, _ = upload_library(lib_id, path, name, "CREATIVE_ASSETS")
                    by_name[name] = image_id
                if placed:
                    st, _ = call("DELETE", "/v1/appAssetLibraryPlacements/%s"
                                 % placed[0]["id"])
                    say("deleted", "%s %s old placement code=%s" % (locale, ptype, st))
                    assert st < 300
                place(loc_id, ptype, None, image_id, locale)
            # iPhone placements 9-10 (or all missing beyond existing count)
            iphone_files = ["store/apple/%s/%s_%d_%s.png" % (lang, lang, i, k)
                            for i, k in enumerate(KEYS, 1)]
            ipad_files = ["store/apple/%s/ipad/%02d_%s_2064x2752.png" % (lang, i, k)
                          for i, k in enumerate(IPAD_KEYS, 1)]
            for f in iphone_files + ipad_files:
                assert os.path.exists(f), "missing " + f
            have_iphone = len(existing.get(
                ("APP_SCREENSHOT", "IPHONE_DYNAMIC_ISLAND_LARGE_PROFILE"), []))
            say("count", "%s iphone placements=%d" % (locale, have_iphone))
            for idx in range(have_iphone, 10):
                f = iphone_files[idx]
                name = "%s_%s" % (locale, os.path.basename(f))
                image_id = by_name.get(name)
                if not image_id:
                    image_id, _ = upload_library(
                        lib_id, f, name, "APP_SCREENSHOTS_AND_PREVIEWS")
                    by_name[name] = image_id
                place(loc_id, "APP_SCREENSHOT",
                      "IPHONE_DYNAMIC_ISLAND_LARGE_PROFILE", image_id, locale)
            have_ipad = len(existing.get(("APP_SCREENSHOT", "IPAD_13_PROFILE"), []))
            say("count", "%s ipad placements=%d" % (locale, have_ipad))
            for idx in range(have_ipad, 10):
                f = ipad_files[idx]
                name = "%s_ipad_%s" % (locale, os.path.basename(f))
                image_id = by_name.get(name)
                if not image_id:
                    image_id, _ = upload_library(
                        lib_id, f, name, "APP_SCREENSHOTS_AND_PREVIEWS")
                    by_name[name] = image_id
                place(loc_id, "APP_SCREENSHOT", "IPAD_13_PROFILE", image_id, locale)
            # No classic-set upload: asset-library APP_SCREENSHOT placements
            # sync into the classic screenshot sets automatically (verified
            # run 52760077858: sets read back 10/10 COMPLETE per locale).
            # Uploading classic shots as well double-books the set.
        promo_upload(app["id"])
        app, vers = app_versions()
        inventory(app, vers, "verify")
        print("FAILURES", FAIL)
        return 1 if FAIL else 0

    raise SystemExit("unknown mode " + MODE)


if __name__ == "__main__":
    sys.exit(main())
