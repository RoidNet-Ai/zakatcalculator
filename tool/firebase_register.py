"""Register the app in the shared Firebase project and write client configs."""
import base64, json, os, sys, time
import requests
from google.oauth2 import service_account
from google.auth.transport.requests import Request

PKG = "com.roidnet.zakatcalculator"
NAME = "Zakat Calculator"
info = json.loads(os.environ["FIREBASE_SA_JSON"])
cred = service_account.Credentials.from_service_account_info(
    info, scopes=["https://www.googleapis.com/auth/cloud-platform"])
cred.refresh(Request())
H = {"Authorization": "Bearer " + cred.token}
B = "https://firebase.googleapis.com/v1beta1"
proj = info["project_id"]
print("project:", proj)

def call(method, url, **kw):
    r = requests.request(method, url, headers=H, timeout=60, **kw)
    if r.status_code >= 300:
        print("ERROR", method, url.split("?")[0], r.status_code, r.text[:600])
        sys.exit(1)
    return r.json()

def wait(op):
    for _ in range(30):
        if op.get("done"):
            return op
        time.sleep(4)
        op = call("GET", f"https://firebase.googleapis.com/v1beta1/{op['name']}")
    print("operation timed out"); sys.exit(1)

def find(kind, key, val):
    for _ in range(2):
        d = call("GET", f"{B}/projects/{proj}/{kind}?pageSize=100&showDeleted=true")
        for a in d.get(kind, []):
            if a.get(key) == val:
                print("found", kind, a.get("state"), a.get("appId"))
                if a.get("state") == "DELETED":
                    wait(call("POST", f"{B}/{a['name']}:undelete", json={"etag": a.get("etag", "")}))
                    a = call("GET", f"{B}/{a['name']}")
                return a
        print("list", kind, "count", len(d.get(kind, [])), "(retry)")
        time.sleep(5)
    return None

os.makedirs("out", exist_ok=True)
sa = call("GET", f"{B}/projects/{proj}:searchApps?pageSize=100&showDeleted=true")
print("searchApps:", [(x.get("platform"), x.get("packageName") or x.get("bundleId"), x.get("state"), x.get("appId")) for x in sa.get("apps", [])])
pr = call("GET", f"{B}/projects/{proj}")
print("project:", pr.get("projectId"), pr.get("state"))
a = find("androidApps", "packageName", PKG)
if not a:
    op = wait(call("POST", f"{B}/projects/{proj}/androidApps",
                   json={"packageName": PKG, "displayName": NAME}))
    print("create op:", json.dumps(op)[:400])
    a = op.get("response") or find("androidApps", "packageName", PKG)
print("android:", a.get("name") if a else None)
print("android app:", a["appId"])
c = call("GET", f"{B}/{a['name']}/config")
open("out/google-services.json", "wb").write(base64.b64decode(c["configFileContents"]))

i = find("iosApps", "bundleId", PKG)
if not i:
    op = wait(call("POST", f"{B}/projects/{proj}/iosApps",
                   json={"bundleId": PKG, "displayName": NAME}))
    i = op.get("response") or find("iosApps", "bundleId", PKG)
print("ios app:", i["appId"])
c = call("GET", f"{B}/{i['name']}/config")
open("out/GoogleService-Info.plist", "wb").write(base64.b64decode(c["configFileContents"]))
print("done")
