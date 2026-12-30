#!/usr/bin/env python3
"""Read-only RevenueCat probe: find the zakatcalculator project and print
its apps, products, entitlements and offerings (ids only, no secrets).
Uses REVENUECAT_DEV_KEY from CI secrets; never prints the key."""
import json
import os
import sys
import urllib.request

KEY = os.environ.get("REVENUECAT_DEV_KEY", "")
if not KEY:
    print("REVENUECAT_DEV_KEY not available to this repo (org secret scope?)")
    sys.exit(2)


def get(path):
    req = urllib.request.Request(
        "https://api.revenuecat.com" + path,
        headers={"Authorization": f"Bearer {KEY}", "Accept": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read() or b"{}")


projects = get("/v2/projects?limit=100").get("items", [])
print(f"projects={len(projects)}")
match = [p for p in projects if "zakat" in p.get("name", "").lower()]
for p in match:
    print("PROJECT", p["id"], p["name"])
    pid = p["id"]
    for kind in ("apps", "products", "entitlements", "offerings"):
        try:
            items = get(f"/v2/projects/{pid}/{kind}?limit=100").get("items", [])
        except Exception as e:  # noqa: BLE001
            print(kind, "ERROR", e)
            continue
        print(kind, len(items))
        for it in items:
            extra = (
                it.get("store_identifier")
                or it.get("lookup_key")
                or it.get("display_name")
                or ""
            )
            print(" ", it.get("id"), it.get("name") or it.get("display_name"), extra)
            if kind == "entitlements":
                prods = get(
                    f"/v2/projects/{pid}/entitlements/{it['id']}/products?limit=100"
                ).get("items", [])
                for pr in prods:
                    print("   entitlement_product", pr.get("id"),
                          pr.get("store_identifier"), pr.get("app_id"))
            if kind == "offerings":
                pkgs = get(
                    f"/v2/projects/{pid}/offerings/{it['id']}/packages?limit=100"
                ).get("items", [])
                for pk in pkgs:
                    print("   package", pk.get("id"), pk.get("lookup_key"),
                          pk.get("product_id"), json.dumps(pk)[:400])
if not match:
    print("NO zakatcalculator project found")
