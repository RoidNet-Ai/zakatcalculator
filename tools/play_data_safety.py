#!/usr/bin/env python3
"""Post Google Play Data Safety for zakatcalculator (CI only).

The CSV source of truth is roidnet-dashboard/apps/data-safety/zakat.csv.
Firebase Analytics was removed in build 13 (Crashlytics only), so the
CSV must not select Other actions (PSL_OTHER_APP_ACTIVITY); this tool
refuses to post a CSV that still does. Data Safety is write-only:
POST 204 acceptance is the evidence, there is no GET/read-back.

Auth from CI env only: PLAY_SA_JSON (service account), PACKAGE_NAME.
"""
import csv
import io
import json
import os
import sys

import requests
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2 import service_account

PACKAGE = os.environ.get("PACKAGE_NAME", "com.roidnet.zakatcalculator")
CSV_URL = ("https://raw.githubusercontent.com/RoidNet-Ai/roidnet-dashboard"
           "/main/apps/data-safety/zakat.csv")
BASE = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" + PACKAGE


def validate(text):
    rows = list(csv.reader(io.StringIO(text)))
    selected = {r[1] for r in rows[1:] if len(r) >= 3
                and r[0].startswith("PSL_DATA_TYPES_")
                and r[2].strip().lower() == "true"}
    blank = []
    for typ in sorted(selected):
        eph = [r for r in rows[1:] if len(r) >= 3 and r[0] ==
               "PSL_DATA_USAGE_RESPONSES:%s:PSL_DATA_USAGE_EPHEMERAL" % typ]
        if not eph or not eph[0][2].strip():
            blank.append(typ)
    print("CSV rows=%d selected=%s blank_ephemeral=%s"
          % (len(rows) - 1, sorted(selected), blank), flush=True)
    assert not blank, "blank ephemeral answers: %s" % blank
    assert "PSL_OTHER_APP_ACTIVITY" not in selected, \
        "Other actions still selected after Firebase Analytics removal"
    assert selected == {"PSL_PURCHASE_HISTORY", "PSL_CRASH_LOGS",
                        "PSL_DEVICE_ID"}, selected
    return selected


def main():
    if not os.environ.get("PLAY_SA_JSON"):
        raise SystemExit("PLAY_SA_JSON secret is empty for this repo")
    r = requests.get(CSV_URL, timeout=60)
    print("GET dashboard zakat.csv ->", r.status_code, flush=True)
    assert r.status_code == 200
    validate(r.text)
    info = json.loads(os.environ["PLAY_SA_JSON"])
    creds = service_account.Credentials.from_service_account_info(
        info, scopes=["https://www.googleapis.com/auth/androidpublisher"])
    creds.refresh(GoogleRequest())
    s = requests.Session()
    s.headers["Authorization"] = "Bearer " + creds.token
    # Prove the Play record exists for this exact package before posting.
    resp = s.post(BASE + "/edits", json={}, timeout=120)
    print("POST edits (record check) ->", resp.status_code, flush=True)
    assert resp.status_code < 300, resp.text[:500]
    edit_id = resp.json()["id"]
    s.delete("%s/edits/%s" % (BASE, edit_id), timeout=120)
    resp = s.post(BASE + "/dataSafety", json={"safetyLabels": r.text},
                  timeout=300)
    print("POST dataSafety ->", resp.status_code, resp.text[:500],
          flush=True)
    assert resp.status_code == 204, "Data Safety POST not accepted"
    print("DATA_SAFETY_POSTED_204", PACKAGE, flush=True)


if __name__ == "__main__":
    sys.exit(main())
