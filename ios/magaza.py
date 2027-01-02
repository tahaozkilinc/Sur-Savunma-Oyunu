"""App Store sayfasini TASLAK olarak doldurur: metinler, kategori, ekran goruntuleri, derleme.
Bos alanlari yazar. Dolu alanlardan yalnizca bizim eski metnimiz (OLD) ve bizim yukledigimiz N.png
resimleri yenilenir; elle girilmis bir seye dokunmaz.
Incelemeye yalniz ios/MAGAZA.txt icinde GONDER satiri varsa ve eksik yoksa gonderir.
Kullanim: python ios/magaza.py [--deneme]   (--deneme: hicbir sey yazmadan ne yapacagini soyler)"""
import glob, hashlib, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

HERE = os.path.dirname(os.path.abspath(__file__))
BUNDLE = "com.tahaozkilinc.sonfener"
SITE = "https://github.com/tahaozkilinc/Sur-Savunma-Oyunu/blob/claude/bold-sagan-0kwsfz/docs/gizlilik.md"
OLD_SITE = "https://tahaozkilinc.github.io/Sur-Savunma-Oyunu/"   # GitHub Pages hic acilmadi
DRY = "--deneme" in sys.argv
OPEN = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
key = open(os.environ["KEY_PATH"]).read()
fails = 0
# Daha once bu betikle yazilan metinler: birebir ayniysa yenisiyle degisir.
OLD = {"privacyPolicyUrl": [OLD_SITE], "supportUrl": [OLD_SITE], "name": ["Son Fener: Kale Savunması", "Last Lantern: Castle Defense", "Son Fener", "Kale Savunması", "KaleSavunması", "Kale Savunmasi"],
       "keywords": ["kule,savunma,strateji,sur,savaş,patron,okçu,büyücü,savaşçı,çevrimdışı,internetsiz,tek el,ordu",
                    "tower,strategy,wall,hero,boss,archer,mage,warrior,offline,no wifi,one hand,army,wave,survival"]}
SWAP = [("Son Fener, tek parmak", "Last Lantern, tek parmak"), ("Last Lantern is a castle defense game", "Last Lantern is a tower defense game")]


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
            errs = json.load(e)["errors"]
            for x in list(errs):   # gonderimde eksikler burada tek tek yazar
                for more in ((x.get("meta") or {}).get("associatedErrors") or {}).values():
                    errs += more
            why = "; ".join("%s: %s" % (x.get("code"), x.get("detail")) for x in errs)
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
    now = row["attributes"]
    need = {k: v for k, v in want.items() if not now.get(k) or (now[k] in OLD.get(k, []) and now[k] != v)}
    if now.get("description") and "description" in want:   # yalniz oyunun adi degisir, metnin gerisi kalir
        d = now["description"]
        for a, b in SWAP:
            d = d.replace(a, b)
        if d != now["description"]:
            need["description"] = d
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
    old = get("appScreenshotSets/%s/appScreenshots" % s["id"]) if s else []
    if old:
        sums = [hashlib.md5(open(f, "rb").read()).hexdigest() for f in files]
        if [o["attributes"].get("sourceFileChecksum") for o in old] == sums:
            print("Ekran goruntuleri zaten guncel:", locale)
            return
        if not all(re.fullmatch(r"\d+\.png", o["attributes"]["fileName"] or "") for o in old):
            print("Elle yuklenmis ekran goruntuleri var, dokunulmadi:", locale)
            return
        # Bir grupta en cok 10 resim olur: once eskiler silinir, sirasi dogru olan yeniler kalir.
        keep = [o["attributes"].get("sourceFileChecksum") for o in old if o["attributes"].get("sourceFileChecksum") in sums]
        if keep != sums[:len(keep)]:
            keep = []
        for o in old:
            if o["attributes"].get("sourceFileChecksum") not in keep:
                write("eski resim silindi %s %s" % (locale, o["attributes"]["fileName"]), "DELETE", "appScreenshots/" + o["id"], None)
        files = files[len(keep):]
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

vers = get("apps/%s/appStoreVersions" % app["id"], filter__platform="IOS")
waiting = [v["attributes"]["appStoreState"] for v in vers if v["attributes"]["appStoreState"] in ("WAITING_FOR_REVIEW", "IN_REVIEW", "PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE", "PROCESSING_FOR_APP_STORE")]
if waiting:
    print("Surum zaten gonderilmis, hicbir seye dokunulmadi:", waiting)
    sys.exit()
ver = next((v for v in vers if v["attributes"]["appStoreState"] in OPEN), None)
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
print("Bitti. Reddedilen alan sayisi: %d." % fails)


# Yas siniri cevaplari oyunun gercek icerigine gore: surekli cizgi film tarzi savas ve kilic, yay, top var; gerisi yok.
NONE = ["alcoholTobaccoOrDrugUseOrReferences", "contests", "gamblingSimulated", "medicalOrTreatmentInformation", "profanityOrCrudeHumor",
        "sexualContentGraphicAndNudity", "sexualContentOrNudity", "horrorOrFearThemes", "matureOrSuggestiveThemes",
        "violenceRealisticProlongedGraphicOrSadistic", "violenceRealistic"]
NO = ["advertising", "gambling", "healthOrWellnessTopics", "lootBox", "messagingAndChat", "parentalControls", "ageAssurance",
      "unrestrictedWebAccess", "userGeneratedContent", "socialMedia", "socialMediaAgeRestricted", "sharedLocation", "datingAndRelationships"]
NOTE = ("Last Lantern is an offline, single-player tower defense game. No account, no sign-in, no network access, no ads and no in-app purchases. "
        "How to play: drag anywhere on the screen to move the hero; the hero attacks automatically. Stand on a marked spot to spend gold on a tower. "
        "The round button at the lower right fires the special move once it is charged by hitting enemies.")


def hazirla():
    if info:
        d = get("appInfos/%s/ageRatingDeclaration" % info["id"])
        now = d["attributes"]
        want = dict({k: "NONE" for k in NONE}, **{k: False for k in NO})
        want.update(violenceCartoonOrFantasy="FREQUENT_OR_INTENSE", gunsOrOtherWeapons="FREQUENT_OR_INTENSE")
        # Apple butun cevaplari tek istekte ister. Biri bile doluysa elle girilmistir, dokunulmaz.
        if all(now.get(k) is None for k in want):
            write("yas siniri", "PATCH", "ageRatingDeclarations/" + d["id"], {"data": {"type": "ageRatingDeclarations", "id": d["id"], "attributes": want}})
        else:
            print("Dolu, dokunulmadi: yas siniri")
    if ver:
        try:
            have = get("appStoreVersions/%s/appStoreReviewDetail" % ver["id"])
        except Refused:
            have = None
        if not have:
            write("inceleme notu", "POST", "appStoreReviewDetails", {"data": {"type": "appStoreReviewDetails", "attributes": {"notes": NOTE, "demoAccountRequired": False},
                  "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver["id"]}}}}})
        # Telif satiri: App Review Information'a elle yazilan ad. Deger kayda yazilmaz.
        who = (have or {}).get("attributes", {})
        who = " ".join(x.strip() for x in (who.get("contactFirstName"), who.get("contactLastName")) if x)
        if not ver["attributes"].get("copyright") and who:
            write("telif", "PATCH", "appStoreVersions/" + ver["id"], {"data": {"type": "appStoreVersions", "id": ver["id"], "attributes": {"copyright": "%d %s" % (time.gmtime().tm_year, who)}}})
    # Calgi kayitlari (VCSL, CC0) ucuncu taraf icerigidir; kullanma hakki var.
    if not app["attributes"].get("contentRightsDeclaration"):
        write("icerik haklari", "PATCH", "apps/" + app["id"], {"data": {"type": "apps", "id": app["id"], "attributes": {"contentRightsDeclaration": "USES_THIRD_PARTY_CONTENT"}}})


hazirla()
app["attributes"] = get("apps/" + app["id"])["attributes"]
if ver:
    ver["attributes"] = get("appStoreVersions/" + ver["id"])["attributes"]


def tutar(row):
    """Fiyat noktasinin kimligi base64 JSON'dur: s=uygulama, t=ulke, p=fiyat kademesi (10000 = ucretsiz)."""
    import base64
    i = row["relationships"]["appPricePoint"]["data"]["id"]
    d = json.loads(base64.urlsafe_b64decode(i + "=" * (-len(i) % 4)))
    return "%s kademe %s" % (d.get("t"), d.get("p"))


def durum():
    """Yayina hazirlik ozeti. Yalniz okur; kisisel bilgilerin degerini yazmaz, dolu mu bos mu der (kayitlar herkese acik)."""
    def look(what, path, show):
        try:
            d = get(path)
            print("DURUM %s: %s" % (what, show(d) if d else "YOK"))
        except Refused as e:
            print("DURUM %s: YOK ya da okunamadi (%s)" % (what, str(e)[:160]))
        except Exception as e:
            print("DURUM %s: okunamadi (%s)" % (what, type(e).__name__))
    full = lambda a, keys: ", ".join("%s=%s" % (k, "dolu" if a.get(k) not in (None, "") else "BOS") for k in keys)
    a = app["attributes"]
    print("DURUM icerik haklari:", a.get("contentRightsDeclaration") or "BOS")
    if info:
        look("yas siniri", "appInfos/%s/ageRatingDeclaration" % info["id"], lambda d: json.dumps(d["attributes"]))
        look("hesaplanan yas", "appInfos/%s" % info["id"], lambda d: json.dumps({k: v for k, v in d["attributes"].items() if "ge" in k and "ating" in k}))
        look("kategori alt 1", "appInfos/%s/primarySubcategoryOne" % info["id"], lambda d: d["id"])
    look("fiyat", "apps/%s/appPriceSchedule" % app["id"], lambda d: "var")
    look("fiyat satirlari", "appPriceSchedules/%s/manualPrices" % app["id"], lambda d: "%d satir" % len(d))
    look("fiyat tutari", "appPriceSchedules/%s/manualPrices?include=appPricePoint" % app["id"], lambda d: ", ".join(tutar(x) for x in d))
    look("ulkeler", "apps/%s/appAvailabilityV2" % app["id"], lambda d: json.dumps(d["attributes"]))
    if ver:
        v = ver["attributes"]
        print("DURUM surum: %s, telif=%s, yayin=%s" % (v["appStoreState"], "dolu" if v.get("copyright") else "BOS", v.get("releaseType")))
        look("inceleme iletisimi", "appStoreVersions/%s/appStoreReviewDetail" % ver["id"], lambda d: full(d["attributes"], ["contactFirstName", "contactLastName", "contactPhone", "contactEmail"]) + ", giris gerekli=%s" % d["attributes"].get("demoAccountRequired"))
        look("derleme", "appStoreVersions/%s/build" % ver["id"], lambda d: "%s sifreleme beyani=%s" % (d["attributes"]["version"], d["attributes"].get("usesNonExemptEncryption")))
        for l in get("appStoreVersions/%s/appStoreVersionLocalizations" % ver["id"]):
            x = l["attributes"]
            print("DURUM metin %s: %s" % (x["locale"], full(x, ["description", "keywords", "supportUrl", "promotionalText"])))
            for st in get("appStoreVersionLocalizations/%s/appScreenshotSets" % l["id"]):
                sh = get("appScreenshotSets/%s/appScreenshots" % st["id"])
                print("DURUM resim %s %s: %s" % (x["locale"], st["attributes"]["screenshotDisplayType"], ", ".join("%s %s" % (o["attributes"]["fileName"], (o["attributes"].get("assetDeliveryState") or {}).get("state")) for o in sh)))


durum()


def gonder():
    if "GONDER" not in open(os.path.join(HERE, "MAGAZA.txt")).read().split():
        print("Incelemeye gonderilmedi (MAGAZA.txt icinde GONDER yok).")
        return
    if fails or not ver:
        print("::warning::Eksik var, incelemeye gonderilmedi.")
        return
    urllib.request.urlopen(SITE, timeout=30).read()   # gizlilik sayfasi acilmiyorsa burada durur
    subs = get("reviewSubmissions", filter__app=app["id"], filter__platform="IOS", filter__state="READY_FOR_REVIEW")
    sub = subs[0] if subs else write("inceleme kaydi", "POST", "reviewSubmissions", {"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"},
                                     "relationships": {"app": {"data": {"type": "apps", "id": app["id"]}}}}})
    if not sub:
        return
    if not get("reviewSubmissions/%s/items" % sub["id"]):
        if not write("surum inceleme kaydina eklendi", "POST", "reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub["id"]}}, "appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver["id"]}}}}}):
            return
    if write("INCELEMEYE GONDERILDI", "PATCH", "reviewSubmissions/" + sub["id"], {"data": {"type": "reviewSubmissions", "id": sub["id"], "attributes": {"submitted": True}}}):
        print("DURUM inceleme:", get("reviewSubmissions/" + sub["id"])["attributes"]["state"], get("appStoreVersions/" + ver["id"])["attributes"]["appStoreState"])


gonder()
