"""App Store Connect hazirligi: uygulama kimligini bulur (yoksa kaydeder), uygulama kaydini denetler.
Ekip kodunu GITHUB_ENV'e TEAM_ID olarak yazar. Anahtar bilgileri ortamdan gelir, ekrana yazilmaz."""
import json, os, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

BUNDLE = "com.tahaozkilinc.sonfener"
key = open(os.environ["KEY_PATH"]).read()


def stop(msg):
    print("::error::" + msg)
    sys.exit(1)


def call(path, body=None):
    now = int(time.time())
    tok = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
                     key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"].strip()})
    rq = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path, data=json.dumps(body).encode() if body else None,
                                headers={"Authorization": "Bearer " + tok, "Content-Type": "application/json"})
    try:
        return json.load(urllib.request.urlopen(rq, timeout=60))
    except urllib.error.HTTPError as e:
        try:
            why = "; ".join("%s: %s" % (x.get("code"), x.get("detail")) for x in json.load(e)["errors"])
        except Exception:
            why = ""
        stop("Apple yaniti %d. %s" % (e.code, why))


q = urllib.parse.urlencode({"filter[identifier]": BUNDLE, "limit": 200})
ids = [d for d in call("bundleIds?" + q)["data"] if d["attributes"]["identifier"] == BUNDLE]
if not ids:
    print("Uygulama kimligi kaydediliyor: " + BUNDLE)
    ids = [call("bundleIds", {"data": {"type": "bundleIds", "attributes": {"identifier": BUNDLE, "name": "Son Fener", "platform": "IOS"}}})["data"]]
team = ids[0]["attributes"]["seedId"]
print("::add-mask::" + team)
open(os.environ["GITHUB_ENV"], "a").write("TEAM_ID=%s\n" % team)
print("Uygulama kimligi hazir: " + BUNDLE)
apps = call("apps?" + urllib.parse.urlencode({"filter[bundleId]": BUNDLE}))["data"]
if not any(a["attributes"]["bundleId"] == BUNDLE for a in apps):
    stop("App Store Connect'te bu kimlikle uygulama kaydi yok. Apps > + > New App ile olustur, sonra yeniden calistir.")
print("Uygulama kaydi bulundu.")
