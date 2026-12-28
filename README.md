# Son Fener (Last Lantern) - geçici ad

Dikey ekran, tek elle oynanan sur savunma oyunu. Godot 4.5, GDScript.
Durum: 1. aşama (tek bölümlük oynanabilir prototip).

## Çalıştırma
Projeyi Godot 4.5 ile aç ve F5'e bas. Fareyle basılı tutup sürüklemek parmak yerine geçer.

## Klasörler
- data/    : denge değerleri ve metinler (JSON)
- models/  : model sahneleri (yer tutucu görseller)
- scripts/ : oyun kodu
- tools/   : model üretici, web derleme, ekran görüntüsü
- web/     : tarayıcı sürümünün sayfası

## Görsel değiştirme
models/ içindeki .tscn dosyasını aynı adla yenisiyle değiştirmek yeter. Kurallar:
- Modelin önü +Z yönüne bakar, ayakları y=0 düzlemindedir.
- hero: isteğe bağlı Staff, LegL, LegR düğümleri canlandırılır.
- arrow_tower_1/2/3: Head adlı düğüm hedefe döner.
- Düşman, altın ve oklar: sahnedeki ilk MeshInstance3D'nin mesh'i kullanılır.
- hero ve sur parçalarına kod ortak malzemeyi (toon_material) atar; dokulu model için bu satırlar kaldırılmalıdır.
tools/build_models.gd çalıştırılırsa models/ içindeki yer tutucular yeniden yazılır.

## Otomatik test
    godot --headless --path . --fixed-fps 30 -- --bot --seed=1
--bot=lazy ilk kuleyi kurup bırakan oyuncuyu, --bot=stress 140 düşmanı dener.

## Grafik ve hız kuralları
- Işık shaders/toon.gdshader içinde köşe başına hesaplanır; sahnede gerçek ışık ve gerçek zamanlı gölge yoktur.
- Zemin ve sabit gölgeler açılışta bir kez dokuya pişirilir (scripts/battle/world.gd).
- Kalabalık birimlerin modeli 600 üçgeni geçmemelidir.
- scripts/core/quality.gd kare hızı düşerse 3D çözünürlüğü azaltır.
- Web sürümünde adresin sonuna #stress eklemek 140 düşmanlı ölçümü başlatır.

## Web derlemesi
    tools/build_web.sh
Çıktı build/site klasörüne yazılır. Godot web dışa aktarma şablonları gerekir.
