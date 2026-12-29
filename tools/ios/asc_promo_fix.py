#!/usr/bin/env python3
"""Fix Guideline 2.3.2 for zakatcalculator: inventory, delete named
promotional images, and resubmit version + all product versions once.

Modes: inspect (read only) | delete (DELETE_SPECS env) | resubmit.
Auth from CI env only: ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID.
Never changes products, prices, availability, or territory settings.
Release type is forced to AFTER_APPROVAL on resubmit (owner rule).
"""
import json, os, sys, time
import jwt, requests

MODE = sys.argv[1] if len(sys.argv) > 1 else "inspect"
API = "https://api.appstoreconnect.apple.com"
BUNDLE = os.environ["BUNDLE_ID"]
TARGET_VERSION = os.environ.get("TARGET_VERSION", "1.0")
TARGET_BUILD = os.environ.get("TARGET_BUILD", "3")

def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now,
                       "exp": now + 900, "aud": "appstoreconnect-v1"},
                      os.environ["ASC_KEY_P8"], algorithm="ES256",
                      headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})

def call(method, path, body=None, **params):
    h = {"Authorization": "Bearer " + token()}
    if body is not None:
        h["Content-Type"] = "application/json"
    r = requests.request(method, API + path, headers=h, params=params,
                         json=body, timeout=120)
    d = r.json() if r.content else {}
    print(method, path, "->", r.status_code, flush=True)
    if r.status_code >= 300:
        print("ERROR", json.dumps(d)[:3000], flush=True)
    return r.status_code, d

def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            st, d = call("GET", url, **params); first = False
            if st >= 300:
                return out
        else:
            d = requests.get(url, headers={"Authorization": "Bearer " + token()},
                             timeout=120).json()
        out += d.get("data", [])
        url = (d.get("links") or {}).get("next")
    return out

def tryall(label, path, **params):
    st, d = call("GET", path, **params)
    if st >= 300:
        print(label, "UNAVAILABLE", st)
        return []
    data = d.get("data") or []
    if isinstance(data, dict):
        data = [data]
    out = list(data)
    url = (d.get("links") or {}).get("next")
    while url:
        d = requests.get(url, headers={"Authorization": "Bearer " + token()},
                         timeout=120).json()
        out += d.get("data", [])
        url = (d.get("links") or {}).get("next")
    return out

def rel_ids(item):
    out = {}
    for rel, rv in (item.get("relationships") or {}).items():
        dd = (rv or {}).get("data")
        if isinstance(dd, dict) and dd.get("id"):
            out[rel] = dd["id"]
        elif isinstance(dd, list):
            out[rel] = [x["id"] for x in dd if x.get("id")]
    return out

def image_line(kind, owner, img):
    a = img.get("attributes") or {}
    asset = a.get("imageAsset") or {}
    print("PROMO_IMAGE", kind, "owner=", owner, "type=", img.get("type"),
          "id=", img.get("id"), "file=", a.get("fileName"),
          "size=", a.get("fileSize"),
          "dims=", "%sx%s" % (asset.get("width"), asset.get("height")),
          "state=", (a.get("assetDeliveryState") or {}).get("state"),
          "attrs=", json.dumps({k: v for k, v in a.items()
                                if k not in ("imageAsset", "uploadOperations")})[:800])

apps = getall("/v1/apps", **{"filter[bundleId]": BUNDLE, "limit": 5})
assert len(apps) == 1, "expected exactly one app for bundle, got %d" % len(apps)
app = apps[0]["id"]
print("APP", app, json.dumps(apps[0].get("attributes") or {}))

versions = getall("/v1/apps/%s/appStoreVersions" % app,
                  **{"filter[platform]": "IOS", "limit": 50})
ver = None
for v in versions:
    a = v["attributes"]
    print("VERSION", a.get("versionString"), a.get("appStoreState"),
          "releaseType=", a.get("releaseType"), "copyright=", a.get("copyright"),
          "id=", v["id"])
    if a.get("versionString") == TARGET_VERSION:
        ver = v
assert ver, "target version not found"
st, bd = call("GET", "/v1/appStoreVersions/%s/build" % ver["id"])
build = bd.get("data") or {}
print("BUILD", build.get("id"), json.dumps(build.get("attributes") or {}))
assert str((build.get("attributes") or {}).get("version")) == TARGET_BUILD, \
    "attached build is not %s" % TARGET_BUILD

for loc in getall("/v1/appStoreVersions/%s/appStoreVersionLocalizations" % ver["id"], limit=50):
    a = loc["attributes"]
    desc = a.get("description") or ""
    print("LOCALIZATION", a.get("locale"), "name=", a.get("name"),
          "subtitle=", a.get("subtitle"),
          "terms_link=", "roidnet.com/links/app-terms" in desc,
          "privacy_link=", "roidnet.com/links/app-privacy" in desc,
          "desc_len=", len(desc))
    for p in tryall("PLACEMENTS", "/v1/appStoreVersionLocalizations/%s/placements" % loc["id"], limit=50):
        print("PLACEMENT", a.get("locale"), p["id"], json.dumps(p.get("attributes") or {}), rel_ids(p))
    for sset in getall("/v1/appStoreVersionLocalizations/%s/appScreenshotSets" % loc["id"], limit=50):
        shots = getall("/v1/appScreenshotSets/%s/appScreenshots" % sset["id"], limit=50)
        complete = sum(1 for s in shots
                       if ((s["attributes"].get("assetDeliveryState") or {}).get("state") == "COMPLETE"))
        print("SCREENSHOT_SET", a.get("locale"),
              sset["attributes"].get("screenshotDisplayType"),
              "count=", len(shots), "complete=", complete)

st, rd = call("GET", "/v1/appStoreVersions/%s/appStoreReviewDetail" % ver["id"])
rda = ((rd.get("data") or {}).get("attributes") or {})
print("REVIEW_DETAIL", st, "notes_len=", len(rda.get("notes") or ""),
      "contact=", rda.get("contactFirstName"), rda.get("contactLastName"),
      "phone_set=", bool(rda.get("contactPhone")), "email_set=", bool(rda.get("contactEmail")))

st, av = call("GET", "/v1/apps/%s/appAvailabilityV2" % app)
print("AVAILABILITY_V2", st, json.dumps((av.get("data") or {}).get("attributes") or {}))
if (av.get("data") or {}).get("id"):
    terr = tryall("TERRITORIES", "/v1/appAvailabilities/%s/territoryAvailabilities" % av["data"]["id"], limit=200)
    print("TERRITORY_AVAILABILITIES", len(terr))

items = [("appStoreVersion", "appStoreVersions", ver["id"], "version " + TARGET_VERSION)]
promo_images = []

for iap in getall("/v1/apps/%s/inAppPurchasesV2" % app, limit=200):
    pid = iap["attributes"].get("productId")
    print("IAP", pid, "state=", iap["attributes"].get("state"),
          "type=", iap["attributes"].get("inAppPurchaseType"), "id=", iap["id"],
          "name=", iap["attributes"].get("name"))
    for path, kind in [("/v1/inAppPurchasesV2/%s/images" % iap["id"], "v1-iap"),
                       ("/v2/inAppPurchases/%s/images" % iap["id"], "v2-iap")]:
        for img in tryall("IAP_IMAGES", path, limit=50):
            image_line(kind, pid, img); promo_images.append(img["id"])
    for iv in tryall("IAP_VERSIONS", "/v2/inAppPurchases/%s/versions" % iap["id"], limit=50):
        print(" IAPVERSION", iv["id"], json.dumps(iv.get("attributes") or {}))
        if (iv.get("attributes") or {}).get("state") in (
                "READY_TO_SUBMIT", "PREPARE_FOR_SUBMISSION", "REJECTED",
                "METADATA_REJECTED", "DEVELOPER_ACTION_NEEDED"):
            items.append(("inAppPurchaseVersion", "inAppPurchaseVersions", iv["id"], pid))
        for img in tryall("IAP_VERSION_IMAGES",
                          "/v2/inAppPurchaseVersions/%s/images" % iv["id"], limit=50):
            image_line("v2-iap-version", pid, img); promo_images.append(img["id"])

for g in getall("/v1/apps/%s/subscriptionGroups" % app, limit=50):
    print("SUB_GROUP", g["id"], json.dumps(g.get("attributes") or {}))
    for gv in tryall("GROUP_VERSIONS", "/v1/subscriptionGroups/%s/versions" % g["id"], limit=50):
        print(" GROUPVERSION", gv["id"], json.dumps(gv.get("attributes") or {}))
        if (gv.get("attributes") or {}).get("state") in (
                "READY_TO_SUBMIT", "PREPARE_FOR_SUBMISSION", "REJECTED",
                "METADATA_REJECTED", "DEVELOPER_ACTION_NEEDED"):
            items.append(("subscriptionGroupVersion", "subscriptionGroupVersions",
                          gv["id"], "subscription group"))
    for sub in getall("/v1/subscriptionGroups/%s/subscriptions" % g["id"], limit=200):
        pid = sub["attributes"].get("productId")
        print("SUB", pid, "state=", sub["attributes"].get("state"), "id=", sub["id"],
              "name=", sub["attributes"].get("name"))
        for path, kind in [("/v1/subscriptions/%s/images" % sub["id"], "v1-sub"),
                           ("/v2/subscriptions/%s/images" % sub["id"], "v2-sub")]:
            for img in tryall("SUB_IMAGES", path, limit=50):
                image_line(kind, pid, img); promo_images.append(img["id"])
        for sv in tryall("SUB_VERSIONS", "/v1/subscriptions/%s/versions" % sub["id"], limit=50):
            print(" SUBVERSION", sv["id"], json.dumps(sv.get("attributes") or {}))
            if (sv.get("attributes") or {}).get("state") in (
                    "READY_TO_SUBMIT", "PREPARE_FOR_SUBMISSION", "REJECTED",
                    "METADATA_REJECTED", "DEVELOPER_ACTION_NEEDED"):
                items.append(("subscriptionVersion", "subscriptionVersions", sv["id"], pid))
            for base in ("/v1/subscriptionVersions/%s/images",
                         "/v2/subscriptionVersions/%s/images"):
                for img in tryall("SUB_VERSION_IMAGES", base % sv["id"], limit=50):
                    image_line("sub-version", pid, img); promo_images.append(img["id"])

for pp in tryall("PROMOTED", "/v1/apps/%s/promotedPurchases" % app, limit=50):
    print("PROMOTED_PURCHASE", pp["id"], json.dumps(pp.get("attributes") or {}), rel_ids(pp))
    for rel in ("promotedPurchaseImages", "image", "images"):
        for img in tryall("PROMOTED_IMAGES",
                          "/v1/promotedPurchases/%s/%s" % (pp["id"], rel), limit=50):
            image_line("promoted-" + rel, pp["id"], img); promo_images.append(img["id"])

print("PROMO_IMAGE_IDS", sorted(set(promo_images)))
print("SUBMISSION_ITEMS_CANDIDATES", [(i[0], i[3], i[2]) for i in items])

subs = getall("/v1/apps/%s/reviewSubmissions" % app,
              **{"filter[platform]": "IOS", "limit": 50})
for rs in subs:
    print("REVIEW_SUBMISSION", rs["id"], json.dumps(rs.get("attributes") or {}))
    for it in getall("/v1/reviewSubmissions/%s/items" % rs["id"], limit=50):
        print(" REVIEW_ITEM", it["id"], json.dumps(it.get("attributes") or {}), rel_ids(it))

if MODE == "inspect":
    sys.exit(0)

if MODE == "delete":
    specs = [s.strip() for s in os.environ.get("DELETE_SPECS", "").split(",") if s.strip()]
    assert specs, "DELETE_SPECS is empty"
    for spec in specs:
        ver_api, typ, iid = spec.split(":", 2)
        assert iid in set(promo_images), "refusing to delete unlisted image " + iid
        st, _ = call("DELETE", "/%s/%s/%s" % (ver_api, typ, iid))
        print("DELETED", spec, st)
        assert st in (200, 204), "delete failed for " + spec
    sys.exit(0)

if MODE == "resubmit":
    assert not set(promo_images), "promotional images still present: %s" % sorted(set(promo_images))
    assert len(rda.get("notes") or "") > 200, "App Review notes missing/thin"
    if ver["attributes"].get("releaseType") != "AFTER_APPROVAL":
        st, _ = call("PATCH", "/v1/appStoreVersions/%s" % ver["id"], {"data": {
            "type": "appStoreVersions", "id": ver["id"],
            "attributes": {"releaseType": "AFTER_APPROVAL"}}})
        print("RELEASE_TYPE_AFTER_APPROVAL", st)
        assert st < 300
    # Cancel unresolved rejected submissions and wait for COMPLETE.
    for rs in subs:
        if (rs.get("attributes") or {}).get("state") == "UNRESOLVED_ISSUES":
            st, _ = call("PATCH", "/v1/reviewSubmissions/%s" % rs["id"], {"data": {
                "type": "reviewSubmissions", "id": rs["id"],
                "attributes": {"canceled": True}}})
            print("CANCEL_UNRESOLVED", rs["id"], st)
            assert st < 300
            for _ in range(60):
                st, d = call("GET", "/v1/reviewSubmissions/%s" % rs["id"])
                state = ((d.get("data") or {}).get("attributes") or {}).get("state")
                print("CANCEL_STATE", rs["id"], state)
                if state == "COMPLETE":
                    break
                time.sleep(10)
            else:
                raise SystemExit("canceled submission did not reach COMPLETE")
    rs_id = None
    fresh = getall("/v1/apps/%s/reviewSubmissions" % app,
                   **{"filter[platform]": "IOS", "limit": 50})
    for rs in fresh:
        if (rs.get("attributes") or {}).get("state") == "READY_FOR_REVIEW":
            rs_id = rs["id"]; print("REUSE_SUBMISSION", rs_id); break
    if not rs_id:
        st, d = call("POST", "/v1/reviewSubmissions", {"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})
        assert st < 300, "create submission failed"
        rs_id = d["data"]["id"]
        print("CREATED_SUBMISSION", rs_id, d["data"].get("attributes"))
    existing = set()
    for it in getall("/v1/reviewSubmissions/%s/items" % rs_id, limit=50):
        for v in rel_ids(it).values():
            existing.update(v if isinstance(v, list) else [v])
    failed = 0
    for rel, typ, rid, label in items:
        if rid in existing:
            print("ADD_ITEM_ALREADY", rel, label, rid); continue
        st, _ = call("POST", "/v1/reviewSubmissionItems", {"data": {
            "type": "reviewSubmissionItems",
            "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": rs_id}},
                rel: {"data": {"type": typ, "id": rid}}}}})
        print("ADD_ITEM", rel, label, rid, st)
        failed += 1 if st >= 300 else 0
    assert not failed, "%d items failed to add" % failed
    st, d = call("PATCH", "/v1/reviewSubmissions/%s" % rs_id, {"data": {
        "type": "reviewSubmissions", "id": rs_id,
        "attributes": {"submitted": True}}})
    print("SUBMIT_PATCH", st, ((d.get("data") or {}).get("attributes") or {}))
    assert st < 300, "submit failed"
    for _ in range(30):
        st, d = call("GET", "/v1/reviewSubmissions/%s" % rs_id)
        attrs = ((d.get("data") or {}).get("attributes") or {})
        print("FINAL_SUBMISSION", rs_id, json.dumps(attrs))
        if attrs.get("state") in ("WAITING_FOR_REVIEW", "IN_REVIEW"):
            break
        time.sleep(10)
    final_items = getall("/v1/reviewSubmissions/%s/items" % rs_id, limit=50)
    for it in final_items:
        print("FINAL_ITEM", it["id"], json.dumps(it.get("attributes") or {}), rel_ids(it))
    for v in getall("/v1/apps/%s/appStoreVersions" % app,
                    **{"filter[platform]": "IOS", "limit": 50}):
        print("VERSION_AFTER", v["attributes"].get("versionString"),
              v["attributes"].get("appStoreState"),
              "releaseType=", v["attributes"].get("releaseType"))
    sys.exit(0)

raise SystemExit("unknown mode " + MODE)
