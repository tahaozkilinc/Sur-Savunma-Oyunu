"""App Store sayfasini TASLAK olarak doldurur: metinler, kategori, ekran goruntuleri, derleme.
Yalnizca bos alanlari yazar, elle girilmis bir seyi degistirmez. Incelemeye GONDERMEZ.
Kullanim: python ios/magaza.py [--deneme]   (--deneme: hicbir sey yazmadan ne yapacagini soyler)"""
import glob, hashlib, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

HERE = os.path.dirname(os.path.abspath(__file__))
BUNDLE = "com.tahaozkilinc.sonfener"
SITE = "https://tahaozkilinc.github.io/Sur-Savunma-Oyunu/"
DRY = "--deneme" in sys.argv
OPEN = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
key = open(os.environ["KEY_PATH"]).read()
fails = 0


class Refused(Exception):
    pass


def call(method, path, body=None):
    now = int(time.time())
    tok = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
                     key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"].strip()})
    rq = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path, method=method, data=json.dumps(body).encode() if body else None,
                                headers={"Authorization": "Bearer " + tok, "Content-Type": "application/json"})
    try:
        raw = urllib.request.urlopen(rq, timeout=60).read()
        return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        try:
            why = "; ".join("%s: %s" % (x.get("code"), x.get("detail")) for x in json.load(e)["errors"])
        except Exception:
            why = ""
        raise Refused("Apple yaniti %d. %s" % (e.code, why))


def get(path, **q):
    q = {k.replace("__", "[") + ("]" if "__" in k else ""): v for k, v in q.items()}
    return call("GET", path + ("?" + urllib.parse.urlencode(q) if q else ""))["data"]


def write(what, method, path, body):
    """Tek bir alan reddedilirse digerleri yine de yazilsin."""
    global fails
    if DRY:
        print("YAZILACAK:", what)
        return None
    try:
        r = call(method, path, body)
        print("TAMAM:", what)
        return r.get("data")
    except Refused as e:
        fails += 1
        print("::warning::%s yazilamadi. %s" % (what, e))
        return None


def localize(kind, parent_kind, parent_id, rel, locale, want, have):
    row = next((d for d in have if d["attributes"]["locale"] == locale), None)
    if row is None:
        return write("%s %s (yeni dil)" % (rel, locale), "POST", kind, {"data": {"type": kind, "attributes": dict(want, locale=locale),
                     "relationships": {rel: {"data": {"type": parent_kind, "id": parent_id}}}}})
    need = {k: v for k, v in want.items() if not row["attributes"].get(k)}
    if need:
        write("%s %s: %s" % (rel, locale, ", ".join(need)), "PATCH", "%s/%s" % (kind, row["id"]), {"data": {"type": kind, "id": row["id"], "attributes": need}})
    else:
        print("Dolu, dokunulmadi: %s %s" % (rel, locale))
    return row


def screenshots(loc_id, locale):
    files = sorted(glob.glob(os.path.join(HERE, "store", "tr" if locale == "tr" else "en-US", "*.png")))
    kind = "APP_IPHONE_67"
    sets = get("appStoreVersionLocalizations/%s/appScreenshotSets" % loc_id)
    s = next((x for x in sets if x["attributes"]["screenshotDisplayType"] == kind), None)
    if s and get("appScreenshotSets/%s/appScreenshots" % s["id"]):
        print("Ekran goruntuleri var, dokunulmadi:", locale)
        return
    if not s:
        s = write("ekran goruntusu grubu " + locale, "POST", "appScreenshotSets", {"data": {"type": "appScreenshotSets", "attributes": {"screenshotDisplayType": kind},
                  "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": loc_id}}}}})
    if not s:
        return
    for f in files:
        raw = open(f, "rb").read()
        d = write("%s %s" % (locale, os.path.basename(f)), "POST", "appScreenshots", {"data": {"type": "appScreenshots", "attributes": {"fileName": os.path.basename(f), "fileSize": len(raw)},
                  "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": s["id"]}}}}})
        if not d:
            continue
        for op in d["attributes"]["uploadOperations"]:
            rq = urllib.request.Request(op["url"], method=op["method"], data=raw[op["offset"]:op["offset"] + op["length"]], headers={h["name"]: h["value"] for h in op["requestHeaders"]})
            urllib.request.urlopen(rq, timeout=120).read()
        write("   yukleme onayi", "PATCH", "appScreenshots/" + d["id"], {"data": {"type": "appScreenshots", "id": d["id"], "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(raw).hexdigest()}}})


text = json.load(open(os.path.join(HERE, "store", "metin.json"), encoding="utf-8"))
text["en-GB"] = text["en-US"]   # kaydin ana dili; ayni Ingilizce metin
short = re.search(r'application/short_version="([^"]+)"', open(os.path.join(HERE, "..", "export_presets.cfg")).read()).group(1)
app = next(a for a in get("apps", filter__bundleId=BUNDLE) if a["attributes"]["bundleId"] == BUNDLE)
print("Uygulama bulundu. Ana dil:", app["attributes"]["primaryLocale"])

infos = get("apps/%s/appInfos" % app["id"])
info = next((i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState")) in OPEN), None)
if info:
    have = get("appInfos/%s/appInfoLocalizations" % info["id"])
    print("Kayitli adlar:", {d["attributes"]["locale"]: d["attributes"]["name"] for d in have})
    for loc, t in text.items():
        localize("appInfoLocalizations", "appInfos", info["id"], "appInfo", loc, {"name": t["name"], "subtitle": t["subtitle"], "privacyPolicyUrl": SITE}, have)
    try:
        cat = get("appInfos/%s/primaryCategory" % info["id"])
    except Refused:
        cat = None
    if cat:
        print("Kategori dolu, dokunulmadi:", cat["id"])
    else:
        c = lambda i: {"data": {"type": "appCategories", "id": i}}
        write("kategori: Oyun, Strateji ve Aksiyon", "PATCH", "appInfos/" + info["id"], {"data": {"type": "appInfos", "id": info["id"], "relationships": {
            "primaryCategory": c("GAMES"), "primarySubcategoryOne": c("GAMES_STRATEGY"), "primarySubcategoryTwo": c("GAMES_ACTION")}}})
else:
    print("Duzenlenebilir uygulama bilgisi yok.")

ver = next((v for v in get("apps/%s/appStoreVersions" % app["id"], filter__platform="IOS") if v["attributes"]["appStoreState"] in OPEN), None)
if ver is None:
    ver = write("surum " + short, "POST", "appStoreVersions", {"data": {"type": "appStoreVersions", "attributes": {"platform": "IOS", "versionString": short},
                "relationships": {"app": {"data": {"type": "apps", "id": app["id"]}}}}})
if ver:
    print("Surum:", ver["attributes"]["versionString"])
    if ver["attributes"]["versionString"] != short:
        write("surum numarasi " + short, "PATCH", "appStoreVersions/" + ver["id"], {"data": {"type": "appStoreVersions", "id": ver["id"], "attributes": {"versionString": short}}})
    have = get("appStoreVersions/%s/appStoreVersionLocalizations" % ver["id"])
    for loc, t in text.items():
        row = localize("appStoreVersionLocalizations", "appStoreVersions", ver["id"], "appStoreVersion", loc,
                       {"description": t["description"], "keywords": t["keywords"], "promotionalText": t["promo"], "supportUrl": SITE}, have)
        if row:
            try:
                screenshots(row["id"], loc)
            except Exception as e:
                fails += 1
                print("::warning::Ekran goruntuleri yuklenemedi (%s): %s" % (loc, e if isinstance(e, Refused) else type(e).__name__))
    # En yeni derleme hala isleniyorsa bekle; yoksa eskisi baglanir.
    for _ in range(60):
        builds = get("builds", filter__app=app["id"], sort="-uploadedDate", limit=5, **{"filter__preReleaseVersion.version": short})
        try:
            ups = get("apps/%s/buildUploads" % app["id"], limit=5)
        except Refused:
            ups = []
        busy = any((u["attributes"].get("state") or {}).get("state") == "PROCESSING" for u in ups)
        if not busy and not (builds and builds[0]["attributes"]["processingState"] == "PROCESSING"):
            break
        time.sleep(30)
    print("Derlemeler:", ", ".join("%s %s" % (b["attributes"]["version"], b["attributes"]["processingState"]) for b in builds))
    try:   # Apple'in reddettigi yuklemeler derleme listesinde cikmaz; nedeni burada yazar.
        for u in get("apps/%s/buildUploads" % app["id"], limit=10):
            at = u["attributes"]
            print("Yukleme:", at.get("cfBundleShortVersionString"), at.get("cfBundleVersion"), at.get("uploadedDate"), json.dumps(at.get("state")))
    except Refused as e:
        print("Yukleme kaydi okunamadi:", e)
    ready = next((b for b in builds if b["attributes"]["processingState"] == "VALID" and not b["attributes"]["expired"]), None)
    if ready:
        write("derleme %s surume baglandi" % ready["attributes"]["version"], "PATCH", "appStoreVersions/%s/relationships/build" % ver["id"], {"data": {"type": "builds", "id": ready["id"]}})
    else:
        print("Bu surum icin islenmis derleme henuz yok (%d tane bekliyor)." % len(builds))
print("Bitti. Reddedilen alan sayisi: %d. Incelemeye gonderilmedi." % fails)
