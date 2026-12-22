# Dijital Kahramanlar — Godot 4 Sürümü

İki takımın yarıştığı dijital güvenlik oyununun **Godot Engine 4.8** ile baştan kurulmuş, tam ekran 3B hâli.
Kurallar, süreler, puanlar ve soru bankaları web/Electron sürümüyle (`../src/App.jsx`) aynıdır; dünyalar,
karakterler, animasyonlar, arayüz ve ses efektleri bu sürüm için sıfırdan yapılmıştır.

Web sürümü olduğu gibi durur; bu klasör ondan bağımsız çalışır.

## Açma ve çalıştırma

1. [Godot 4.8](https://godotengine.org/download) (standart sürüm, .NET gerekmez) indirin.
2. Godot'u açın → **İçe Aktar (Import)** → bu klasördeki `project.godot` dosyasını seçin.
3. **F5** (Projeyi Çalıştır) ile başlatın.

Komut satırından:

```bash
godot --path godot
```

Oyun ilk açılışta bilgisayarın hızını ölçer ve görüntü kalitesini kendisi seçer; **Ayarlar → Genel**
bölümünden elle de değiştirilebilir. Ekran kartı Vulkan / Direct3D 12 desteklemiyorsa (eski akıllı tahtalar)
Godot otomatik olarak OpenGL (Compatibility) moduna geçer. Elle denemek için:

```bash
godot --path godot --rendering-method gl_compatibility
```

## Dışa aktarma (exe / Linux)

`export_presets.cfg` içinde iki hazır ayar var: **Windows Desktop** ve **Linux**.

1. Editörde **Editor → Manage Export Templates → Download and Install** (bir kez).
2. **Project → Export** → ayarı seçin → **Export Project**.

Komut satırından:

```bash
godot --headless --path godot --export-release "Windows Desktop" build/windows/DijitalKahramanlar.exe
```

```bash
godot --headless --path godot --export-release "Linux" build/linux/DijitalKahramanlar.x86_64
```

Çıktılar `godot/build/` altına yazılır (git'e eklenmez). Soru bankaları (`data/*.json`) pakete dahildir.

## Oyunlar

Sıra `data/defaultSession.json` içindeki `games` dizisiyle belirlenir (web ile aynı):

| Oyun | Betik (`scripts/games/`) | Dünya |
| --- | --- | --- |
| Balon | `balloon_game.gd` | Gökyüzü adasında lunapark; dartla balon patlatma |
| Solucan | `worm_game.gd` | Meyve bahçesi; tarlada gezen solucan |
| Boşluk Doldurma | `bridge_game.gd` | Hazine lagünü; her doğru cevapta bir taş ileri |
| Bardak | `cup_game.gd` | Sihirbaz sahnesi; perdeler, spotlar, karışan bardaklar |
| Eşleştirme | `match_game.gd` | Oyun odası; 40 resimli kalın kartlar |
| Virüs Avı | `maze_game.gd` | Oyuncak şehir; sokak labirenti ve dört virüs |
| Puzzle | `puzzle_game.gd` | Çalışma masası; gerçek yapboz kesimli parçalar |

Akış: **başlık → harita → hazırlık → geri sayım → oyun → sonuç → sıradaki takım / harita → ödül töreni.**
Takım değişimleri ve ekran geçişleri `scripts/screens/transition_layer.gd` ile yapılır; perde kapalıyken sahne değişir,
hiçbir anda boş zemin görünmez.

Ekranlar (`scripts/screens/`): başlık, harita, puzzle zorluk seçimi, ödül töreni, duraklatma, ayarlar,
geliştirici kısayolları.

### Virüs Avı (web'deki "Pacman")

Puanlar (+1 veri parçası, +10 kalkan, +30 virüs yakalama, tüm parçalar +50) ve 3 can web ile aynıdır; oynanan
karakter sırası gelen takımın kahramanıdır. Web sürümündeki iki hata bu sürümde yoktur: kalkan alınınca virüsler
gerçekten kaçar ve yakalanan virüs yuvasına takılmadan döner.

### Puzzle

Resimler kareye **ortadan kırpılır**; önizleme ve parçalar aynı kırpımı kullanır.

## Kontroller

- **Fare / dokunmatik** (akıllı tahta): bütün oyunlar.
- **Ok tuşları veya WASD:** Solucan ve Virüs Avı. Fareyle ya da parmakla yön vermek de mümkündür.
- **Esc** veya sağ üstteki düğme: duraklatma menüsü (devam et, turu yenile, ayarlar, ana menü, oyundan çık).
- **F11** veya **Alt+Enter:** tam ekran aç/kapat.
- **Ayarlar:** ses ve görüntü, özel sorular, puzzle resimleri, Geliştirici Modu. Geliştirici Modu açıkken
  her ekrana doğrudan atlayan kısayollar görünür.

## Kayıt

Oturum (puanlar, sıra, ayarlar, özel sorular) `user://session.json` dosyasına yazılır; özel puzzle resimleri
`user://custom_puzzles/` altına kopyalanır. Windows'ta `user://`:
`%APPDATA%\Godot\app_userdata\Dijital Kahramanlar\`.
Oturum şeması sürümlüdür (`schemaVersion`); uyuşmazsa varsayılana döner.

## Klasör yapısı

```
scenes/main.tscn     Kök sahne (scripts/screens/main.gd: ekran akışı ve geçişler)
scripts/autoload/    Game (oturum, tur, puan), Sound (müzik, efekt), Assets (model, malzeme), Quality (görüntü kalitesi)
scripts/core/        Renk paleti, oyun bilgileri, soru bankası
scripts/world/       Kahraman animasyonu, kamera, ışık takımları, parçacıklar, yapboz kesici, dekor
scripts/ui/          Oyuncak düğme ve paneller, zıplayan yazılar, rozetler, süre göstergesi
scripts/games/       Level (ortak iskelet) ve yedi oyun
scripts/screens/     Ekran akışı, geçiş perdesi, başlık, harita, zorluk seçimi, ödül töreni, duraklatma, ayarlar
shaders/             Su, gökyüzü, zemin, kumaş, yaprak, yüz ekranı, sahne ışığı, arayüz paneli, geçiş perdesi, buzlu cam
data/                Soru bankaları (web ile aynı JSON dosyaları)
assets/              Modeller, resimler, sesler, yazı tipi
art_src/             Modelleri, resimleri ve sesleri üreten kaynak betikler (oyuna dahil edilmez)
```

## Görsel ve sesleri yeniden üretme

3B modellerin tamamı koddan modellenir. Python 3.13 ortamında `bpy`, `numpy` ve `Pillow` gerekir.

```bash
cd godot/art_src && python build.py
```

Yalnızca birkaç model için adlarını yazmak yeterlidir:

```bash
cd godot/art_src && python build.py hero_a chest
```

Kart ve arayüz resimleri `build_images.py`, ses efektleri `build_audio.py`, rozet yüzleri `render_avatars.gd`,
uygulama simgesi ve açılış görseli `render_brand.gd` ile üretilir. Yeni modelden sonra bir kez
`godot --headless --path godot --import` çalıştırın.

Kaynak ve lisans notları: `assets/images/SOURCES.md`, `assets/audio/SOURCES.md`, `assets/fonts/Baloo2-OFL.txt`.
