# Son Fener (Last Lantern) - geçici ad

Dikey ekran, tek elle oynanan sur savunma oyunu. Godot 4.5, GDScript.
Durum: 3. aşama (30 bölüm, 3 bölge, patronlar, 3 kule türü, ek modlar).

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

## Otomatik test
    godot --headless --path . res://scenes/battle.tscn --fixed-fps 30 -- --bot --seed=1 --hero=mage
--bot=lazy ilk kuleyi kurup bırakan oyuncuyu, --bot=stress 140 düşmanı dener.

--level=12 bölümü, --hard zorlu hâlini, --mode=endless|daily|bosses modu seçer; --as=12 o bölüme gelmiş ortalama bir oyuncunun gücünü kurar.
Fizik ve mantık kurallarını her karede denetleyen hata avcısı:
    godot --headless --path . -s tools/check_rules.gd --fixed-fps 30 -- --bot --level=7 --as=7

## Bölümler ve modlar
- data/levels.json: bölgeler (renk, ağaç), yollar, inşa alanları, 30 bölümlük liste. Dalgaları scripts/core/stage.gd bu listeden kurar.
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
