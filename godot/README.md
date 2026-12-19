# Dijital Kahramanlar — Godot 4 Sürümü

Bu klasör, web/Electron sürümündeki (`../src/App.jsx`) **tüm oyunların Godot Engine 4.8'e taşınmış hâlidir**.
Akış, puanlama, süreler, soru bankaları ve arayüz tasarımı (piksel butonlar, renkler, Jersey 15 yazı tipi)
web sürümüyle aynıdır; oyun sahneleri gerçek 3D olarak yeniden kuruldu.

Web sürümü olduğu gibi duruyor; bu klasör ondan bağımsız çalışır.

## Açma ve çalıştırma

1. [Godot 4.8](https://godotengine.org/download) (standart sürüm, .NET gerekmez) indirin.
2. Godot'u açın → **İçe Aktar (Import)** → bu klasördeki `project.godot` dosyasını seçin.
3. **F5** (Projeyi Çalıştır) ile başlatın.

Komut satırından:

```bash
godot --path godot
```

Ekran kartı Vulkan / Direct3D 12 desteklemiyorsa (eski akıllı tahtalar) Godot otomatik olarak
OpenGL (Compatibility) moduna geçer; oyunlar bu modda da çalışır, ışık ve parıltılar biraz farklı görünür.
Elle denemek için:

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

| Oyun | Godot betiği | Not |
| --- | --- | --- |
| Balon | `scripts/games/balloon_game.gd` | 3D balonlar, doğru seçeneği patlat |
| Yılan | `scripts/games/worm_game.gd` | Puanlı yemler, soru katmanı |
| Boşluk Doldurma | `scripts/games/bridge_game.gd` | 3D adalar, basamak taşları, zıplayan robot |
| Bardak | `scripts/games/cup_game.gd` | 3D bardaklar ve karıştırma |
| Eşleştirme | `scripts/games/match_game.gd` | Kart çevirme, 40 bilişim simgesi |
| Virüs Avı | `scripts/games/maze_game.gd` | Web'deki "Pacman" oyununun yerine |
| Puzzle | `scripts/games/puzzle_game.gd` | Önizleme → saçılma → sürükle-bırak |

Ekranlar: `scripts/screens/` (giriş, puzzle zorluk seçimi, kazanan, ayarlar, geliştirici kısayolları).

### Virüs Avı (eski adıyla Pacman)

Labirent, virüsler (Truva Virüsü, Casus Yazılım, Solucan Virüsü, Fidye Virüsü), puanlar (+1 nokta, +10 antivirüs,
+30 virüs temizleme, tüm noktalar +50) ve 3 can web ile aynıdır. Oyuncu karakteri özgün bir tasarım:
ekran yüzlü beyaz **Kalkan Bot** antivirüs robotu.

Web sürümündeki iki hata bu sürümde düzeltildi:

- Antivirüs (büyük nokta) yenince virüsler artık gerçekten korkuyor; web'de aynı adımda normale dönüyorlardı.
- Yenen virüsler yuvaya güvenilir şekilde dönüyor (en kısa yol araması); web'deki açgözlü seçim bazı
  hücrelerde ileri-geri takılıp kalıyordu.

### Puzzle

Görseller kareye **ortadan kırpılır**; önizleme ve parçalar aynı kırpımı kullanır. (Web'de önizleme
kırpılıyor, parçalar ise görseli kareye esnetiyordu; kare olmayan görsellerde ikisi uyuşmuyordu.)

## Kontroller

- Fare / dokunmatik (akıllı tahta) — tüm oyunlar.
- Virüs Avı: ok tuşları veya WASD; tahtaya tıklayarak/dokunarak yön verme.
- **F11** veya **Alt+Enter**: tam ekran aç/kapat. **Esc**: ayarları kapat.
- Sağ üstteki dişli: Ayarlar (özel sorular, puzzle görselleri, Geliştirici Modu).
  Geliştirici Modu açıkken sol üstte her ekrana atlama kısayolları görünür.

## Kayıt

Oturum (puanlar, sıra, ayarlar, özel sorular) `user://session.json` dosyasına kaydedilir;
özel puzzle görselleri `user://custom_puzzles/` altına kopyalanır. Windows'ta `user://`:
`%APPDATA%\Godot\app_userdata\Dijital Kahramanlar\`.
Oturum şeması sürümlüdür (`schemaVersion`); uyuşmazsa varsayılana döner.

## Klasör yapısı

```
scenes/main.tscn          Kök sahne (scripts/screens/main.gd)
scripts/autoload/         Game (oturum durumu, tur akışı, puan), Sound (müzik ve efektler)
scripts/core/             Renk paleti, soru bankası yardımcıları
scripts/ui/               Piksel buton, mürekkep çerçeve, başlık kutuları, konfeti
scripts/games/            Yedi oyun (GameScreen tabanlı)
scripts/screens/          Giriş, puzzle zorluk, kazanan, ayarlar, geliştirici paneli
scripts/three/            Prosedürel 3D modeller (MeshKit, teknoloji nesneleri, Virüs Avı karakterleri)
shaders/                  Arka plan ızgarası, su, neon duvar, kalkan, portal vb.
data/                     Soru bankaları (web ile aynı JSON dosyaları)
assets/                   Ses, yazı tipi, görseller, GLB modeller
```

## Kaynaklar

- 3D modeller (`assets/models`): web sürümüyle aynı GLB dosyaları; diğer 3D nesneler (Kalkan Bot,
  virüsler, bardaklar, kupa vb.) kodla üretilir (`scripts/three/`).
- Ses: `assets/audio/SOURCES.md`. Görseller: `assets/images/SOURCES.md`.
- Yazı tipi: Jersey 15 (SIL Open Font License, `assets/fonts/OFL-Jersey15.txt`).
