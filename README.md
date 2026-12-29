# Son Fener (Last Lantern) - geçici ad

Dikey ekran, tek elle oynanan sur savunma oyunu. Godot 4.5, GDScript.
Durum: 4. aşama (ses ve müzik, görünen ekipman, yol kuleleri, reklam ve mağaza yer tutucuları, son denge).

## Çalıştırma
Projeyi Godot 4.5 ile aç ve F5'e bas. Fareyle basılı tutup sürüklemek parmak yerine geçer.

## Klasörler
- data/    : denge değerleri ve metinler (JSON)
- models/  : model sahneleri (yer tutucu görseller), models/heroes: kahramanlar (.glb)
- art/     : kahramanların Blender tasarım dosyaları (Python)
- scripts/ : oyun kodu
- tools/   : model üretici, web derleme, ekran görüntüsü
- web/     : tarayıcı sürümünün sayfası

## Görsel değiştirme
models/ içindeki .tscn dosyasını aynı adla yenisiyle değiştirmek yeter. Kurallar:
- Modelin önü +Z yönüne bakar, ayakları y=0 düzlemindedir.
- Kahramanlar: models/heroes/*.glb. İskelette torso, head, armL/R, foreL/R, propL/R, cape1/2 kemikleri; animasyonlarda idle, run, attack, special, cheer bulunmalıdır.
- {arrow,bomb,frost}_tower_1..4: Head adlı düğüm hedefe döner.
- Düşman, altın ve oklar: sahnedeki ilk MeshInstance3D'nin mesh'i kullanılır.
- Kahramanlara ve sur parçalarına kod ortak malzemeyi (toon_material) atar; dokulu model için bu satırlar kaldırılmalıdır.
tools/build_models.gd çalıştırılırsa models/ içindeki yer tutucular yeniden yazılır.

## Kahramanlar
Değerler, ustalıklar, geliştirme fiyatları ve Kor ödülleri data/heroes.json içindedir.
Modelleri yeniden üretmek (Python 3.13 ve "pip install bpy==5.3.1" gerekir):
    python art/heroes.py [warrior mage ranger] [--render KLASOR]

## Karakter gelişimi
- data/powers.json: savaşta seviye atlayınca çıkan güç kartları
- data/items.json: ekipman, kademeler, düşme oranları, birleştirme sayısı
- data/talents.json: yetenek ağacı ve hesap seviyesi
Üçü de aynı biçimi kullanır: "add" değere eklenir, "mul" oranla çarpılır. Değer adları data/heroes.json içindedir.
Simgeyi değiştirmek için assets/icons/AD.png koymak yeterlidir.

## Kahraman kıyafetleri
Kahraman seviye 1, 5, 10 ve 15'te kıyafet değiştirir (köylü, asker, şövalye, usta). Dördü de art/heroes.py içinde çizilir: ilki models/heroes, diğerleri models/gear/<ad>_t1..3.res olur (tools/import_gear.gd aktarır).
Menüde shaders/toon_skin_hd.gdshader kumaş, deri, örgü zırh, ahşap ve metal dokusunu ekler; savaşta sade gölgeleyici çalışır.

## Arazi
data/levels.json yollarındaki üçüncü sayı yolun yüksekliğidir. scripts/battle/world.gd tepeleri buradan kurar.

## Ekipmanın görünüşü
Parçalar art/gear.py içinde çizilir ve kahramanla aynı iskeleti kullanır. Eflatun (TRIM) kısımlar oyunda kademe rengini alır:
    python art/gear.py [warrior mage ranger]
    godot --headless --path . -s tools/import_gear.gd

## Ses
Ses efektleri art/sounds.py ile üretilir. Müzikler art/music.py içinde bestelenir ve VCSL kütüphanesindeki gerçek çalgı kayıtlarıyla (CC0, assets/audio/LISANS.txt; VCSL değişkeni klasörü gösterir) kaydedilir; numpy, soundfile ve ffmpeg gerekir. Bir sesi değiştirmek için assets/audio içindeki dosyayı aynı adla değiştirmek yeter. Ses düzeyleri data/sounds.json içindedir.

## Reklam ve satın alma (yer tutucu)
Gerçek reklam ya da ödeme YOKTUR. Pencereleri scripts/core/shop.gd açar; gerçek SDK bağlanırken yalnızca _ad_begin() ve _pay() değişir.
Ürünler, ödüller ve günlük sınırlar data/shop.json içindedir. Yayından önce "sandbox" false yapılırsa bütün düğmeler gizlenir.

## Otomatik test
    godot --headless --path . res://scenes/battle.tscn --fixed-fps 30 -- --bot --seed=1 --hero=mage
--bot=lazy ilk kuleyi kurup bırakan oyuncuyu, --bot=stress 140 düşmanı dener.

--level=12 bölümü, --hard zorlu hâlini, --mode=endless|daily|bosses modu seçer; --as=12 o bölüme gelmiş ortalama bir oyuncunun gücünü kurar.
Fizik ve mantık kurallarını her karede denetleyen hata avcısı:
    godot --headless --path . -s tools/check_rules.gd --fixed-fps 30 -- --bot --level=7 --as=7

## Bölümler ve modlar
- data/levels.json: bölgeler (renk, ağaç), yollar, inşa alanları, 30 bölümlük liste. Dalgaları scripts/core/stage.gd bu listeden kurar.
- Zorluk: data/levels.json "heat" alanı. Rahat kazanan oyuncunun sonraki savaşı biraz sertleşir, kaybedeninki yumuşar (scripts/core/save_data.gd).
- Ekipman resimleri: "xvfb-run godot --path . -s tools/item_icons.gd" 3B parçalardan assets/items klasörünü üretir.
- Kule yeri: üzerinde durunca kurulur. Kurulan kulenin yakınına gelince altın kuleye akar, dolunca kule yükselir (scripts/battle/build_pad.gd, REACH).
- Yol kenarı kuleleri: haritalar değişince "python tools/place_pads.py" uygun yerleri yeniden seçer.
- data/modes.json: ek modlar, günlük kurallar, günlük hediye ve yıldız sandıkları
- data/enemies.json: düşmanlar ve patron yetenekleri

## Kuleler
    python art/towers.py arrow|bomb|frost
    godot --headless --path . -s tools/import_towers.gd

## Grafik ve hız kuralları
- Işık shaders/toon.gdshader içinde köşe başına hesaplanır; sahnede gerçek ışık ve gerçek zamanlı gölge yoktur.
- Zemin ve sabit gölgeler açılışta bir kez dokuya pişirilir (scripts/battle/world.gd).
- Kalabalık birimlerin modeli 600 üçgeni geçmemelidir.
- scripts/core/quality.gd kare hızı düşerse 3D çözünürlüğü azaltır.
- Web sürümünde adresin sonuna #stress eklemek 140 düşmanlı ölçümü başlatır.

## Web derlemesi
    tools/build_web.sh
Çıktı build/site klasörüne yazılır. Godot web dışa aktarma şablonları gerekir.

## iOS (TestFlight)
.github/workflows/testflight.yml oyunu derler ve TestFlight'a yükler. ios/YUKLE.txt içindeki sayıyı artırıp göndermek yeni bir yükleme başlatır.
Depo ayarlarında ASC_ISSUER_ID, ASC_KEY_ID ve ASC_KEY_P8 gizli kayıtları gerekir. Uygulama kimliği: com.tahaozkilinc.sonfener

## Düşman modelleri
art/units.py 14 karakteri üretir; art/make_units.sh hepsini üretip oyuna aktarır. Her askerin üç kopyası vardır: tam (kartlar), _lite (savaş), _crowd (sahada 60'tan çok düşman varken).
Bacak ve kol hareketi shaders/toon.gdshader içinde yapılır; uzuv bilgisi modelin UV'sindedir.

## Logo, giriş ve mağaza
art/logo.py simgeyi ve logonun katmanlarını Blender Cycles ile çizer; art/logo_join.py katmanları birleştirip assets/ui içine yazar. Yazı tipi Cinzel (art/cinzel-900.ttf, SIL OFL).
scripts/ui/intro.gd yalnızca logonun oynadığı 2,5 saniyelik açılıştır; dokununca geçilir.
ios/store mağaza metinlerini ve ekran görüntülerini tutar; görüntüleri tools/store_shots.sh üretir.
ios/magaza.py App Store sayfasının boş alanlarını taslak olarak doldurur, incelemeye göndermez. ios/MAGAZA.txt içindeki sayı değişince .github/workflows/magaza.yml çalışır.
docs/index.html gizlilik ve destek sayfasıdır.
Reklam ve satın alma yer tutucuları telefonda hiç görünmez (scripts/core/shop.gd).

## Zorluk
data/levels.json: "tough" tüm düşmanların canını ve hasarını bölüm ilerledikçe artırır, "elite" seçkin askerleri ayarlar.
- Haritalar: data/levels.json icinde 15 yol (a..o) var; "scenes" her yolun nehrini, tepesini, koyunu ve temasini, "looks" bolge ici renk degisimini verir. Yapilar scripts/battle/props.gd icinde kodla cizilir. 16. bolumden sonra haritalar aynalanir.
- Gorunur gelistirmeler: scripts/core/hero_model.gd _extras(). Can zirh parcasi, hiz tuy, toplama altin, hasar silah tasi ekler; hepsi kahramanin tek agina katilir, ek cizim cagrisi olmaz. Savasta secilen gucler cevrede donen taslardir (hero.gd _gems).
