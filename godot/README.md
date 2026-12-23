# Dijital Kahramanlar — Mobil Oyun

Küçük çocuklar için dijital farkındalık oyunları. **Noirlang** adına, **Godot Engine 4.8** ile telefon ve tablet
için yapılmıştır. Tek oyuncu oynar; Dijital Gezegen'i parmağıyla çevirir, istediği oyunu istediği an açar.
Sıra, takım, kazanan ya da kaybeden yoktur.

- Okuma bilmeyen çocuk da oynar: bütün yönergeler, sorular ve öğütler seslidir.
- İnternet, reklam, satın alma ve hesap yoktur; hiçbir kişisel bilgi toplanmaz.
- Bütün 3B modeller, resimler, müzikler ve ses efektleri bu oyun için `art_src/` içindeki betiklerle üretilmiştir.

Bu klasör web/Electron sürümünden (`../src`) bağımsızdır. Akıllı tahta için yapılan **iki takımlı eski Godot
sürümü** git geçmişinde `75d1676` kaydındadır:

```bash
git worktree add ../iki-takimli 75d1676
```

## Açma ve çalıştırma

1. [Godot 4.8](https://godotengine.org/download) (standart sürüm, .NET gerekmez) indirin.
2. Godot'u açın → **İçe Aktar (Import)** → bu klasördeki `project.godot` dosyasını seçin.
3. **F5** ile başlatın. Bilgisayarda fare parmak yerine geçer.

Komut satırından:

```bash
godot --path godot
```

## Kontroller ve öğretici

- **Dengeli Solucan** ve **Virüs Avı** sol alttaki yönlendirme koluyla (`scripts/ui/joystick.gd`) oynanır.
- Bir oyuna ilk girişte `scripts/ui/tutorial.gd` nasıl oynandığını hareketli resimler ve sesle gösterir. Hazırlık
  ekranındaki soru işareti öğreticiyi yeniden açar.

## Oyunlar

| Oyun | Çocuk ne yapar? | Ne öğrenir? | Betik |
| --- | --- | --- | --- |
| Nazik Balonlar | Kötü sözlü balonları patlatır, güzel sözlüleri uçurur | Nazik mesaj, siber zorbalık | `balloon_game.gd` |
| Tablet Doktoru | Hasta cihaza doğru aleti seçip elleriyle iyileştirir | Temizlik, güncelleme, antivirüs, şarj | `doctor_game.gd` |
| Virüs Avı | Oyuncak şehirde veri toplar; paraşütle inen güncellemenin kalkanıyla virüsleri karantinaya gönderir | Virüs, güncelleme ve karantina | `maze_game.gd` |
| Sır Kasası | Sır olanı kasaya, olmayanı panoya fırlatır | Kişisel bilgi | `secret_game.gd` |
| Dengeli Solucan | Solucanı oyuncak ve meyveye götürür, ekranı azaltır | Ekran süresi dengesi | `worm_game.gd` |
| Kapıdaki Kim? | Gelene bakar, arkadaşına açar, yabancıya açmaz | Yabancı ve sahte hesap | `door_game.gd` |
| Şifre Kulesi | Her blokta karar verir: harf, sayı ve işareti kuleye bırakır; ad, doğum günü gibi kolay tahmin edilene dokunmaz | Güçlü şifre | `tower_game.gd` |
| Hafıza Kartları | Aynı iki kartı bulur | Dijital dünyanın kavramları | `match_game.gd` |
| Tuzak Kapanı | Tuşlardan çıkan tuzak pencereleri kapatır | Oltalama, sahte hediye | `trap_game.gd` |
| Hazine Yolu | Sesli soruyu dinler, doğru taşa basar | Günlük doğru davranışlar | `bridge_game.gd` |
| Foto Dedektifi | İki resim arasındaki farkı bulur | Değiştirilmiş, sahte görüntü | `photo_game.gd` |
| Mola Dansı | Kahramanın hareketlerini tekrarlar | Mola vermek | `dance_game.gd` |
| Anahtar Nerede? | Anahtarı saklayan bardağı izler | Dikkat, şifreni gözden ayırmama | `cup_game.gd` |
| Yapboz | Resim ve parça sayısı seçer, parçaları yerleştirir | Resimlerdeki doğru alışkanlıklar | `puzzle_game.gd` |

### Kurallar ve ilerleme

- Doğru her hareket üstteki **yıldız yolunu** doldurur. Yanlışta puan düşmez, oyun bitmez; anlatıcı doğrusunu söyler.
- Oyun sonunda en az bir yıldız kazanılır. Üç yıldız o oyunun zorluğunu bir artırır, bir yıldız bir azaltır (1–5).
- Yıldızlar **11 şapka** açar (`scripts/core/wardrobe.gd`). Her oyun ayrıca üç öğüt **çıkartması** verir (toplam 42).
- Çocuk bir süre dokunmazsa el işareti ne yapacağını gösterir. Süre, anlatıcı susunca başlar; soru sorulan oyunlarda
  çocuk düşünsün diye daha uzundur. Sağ üstteki hoparlör son yönergeyi tekrar okur.
- Tableti tutan elin parmağı ekrana değse de oyun şaşırmaz: sıra, en son basan ya da gerçekten kıpırdayan parmaktadır.
- Telefonun geri hareketi oyunda duraklatır, gezegende "Çıkıyor musun?" diye sorar; oyun yanlışlıkla kapanmaz.
- **Ebeveyn köşesi** (gezegendeki dişli, çarpma sorusuyla açılır): ses düzeyleri, titreşim, görüntü kalitesi, mola
  süresi ve ilerlemeyi sıfırlama. Seçilen süre dolunca oyun bölünmez; oyun bittiğinde mola ekranı açılır.

## Android

`export_presets.cfg` içindeki **Android** ayarı hazırdır: paket adı `tr.noirlang.dijitalkahramanlar`, Android 7 ve
üstü, yatay tam ekran, yalnızca titreşim izni. Eski ve ucuz tabletlerde de çalışsın diye 64 bit (arm64) ile 32 bit
(armeabi-v7a) birlikte paketlenir; yalnız arm64 bırakılırsa APK yaklaşık 28 MB küçülür.

1. Editörde **Editor → Manage Export Templates → Download and Install** (bir kez).
2. **Editor → Editor Settings → Export → Android**: Java SDK ve Android SDK yollarını gösterin; ikisi de yoksa editör
   indirip kurmayı önerir.
3. Denemek için telefonu USB ile bağlayıp editörün sağ üstündeki Android simgesine basın, ya da:

```bash
mkdir -p godot/build/android && godot --headless --path godot --export-debug "Android" build/android/DijitalKahramanlar.apk
```

**Google Play** için Noirlang'ın kendi imza anahtarı gerekir. **Project → Export → Android → Keystore** bölümünde
anahtarı seçin (şifreler `.godot/export_credentials.cfg` içinde kalır, git'e girmez), **Gradle Build** açıp biçimi
AAB yapın ve **Export Project** deyin. Her yayında `version/code` değerini artırın.

### Otomatik APK (GitHub)

`main` ya da `claude/exciting-volta-qhkbp3` dalına `godot/` altında bir değişiklik gönderilince GitHub
(`.github/workflows/android.yml`) oyunu dener, APK'yı derler ve deponun **Releases** sayfasına koyar. Bir denetim
başarısız olursa sürüm çıkmaz. `version/code` kendiliğinden artar; yeni APK eskisinin üstüne kurulur, ilerleme silinmez.

Bu APK'lar `.github/android/deneme.keystore` ile imzalanır. Şifresi herkesçe bilinen bir **deneme** anahtarıdır; Google
Play için kullanmayın.

## iOS

**iOS** ayarı Xcode projesi üretir; derlemek için Mac, Xcode ve Apple geliştirici hesabı gerekir. Dışa aktarmadan önce
ayardaki **App Store Team ID** alanını doldurun.

## Windows ve Linux

```bash
mkdir -p godot/build/windows && godot --headless --path godot --export-release "Windows Desktop" build/windows/DijitalKahramanlar.exe
```

```bash
mkdir -p godot/build/linux && godot --headless --path godot --export-release "Linux" build/linux/DijitalKahramanlar.x86_64
```

Klavye: oklar / WASD, rakamlar, boşluk ve Enter; **Esc** geri ya da duraklat, **F11** tam ekran. Çıktılar
`godot/build/` altına yazılır (git'e eklenmez).

## İçeriği değiştirme

Bütün metinler `data/` içindedir:

| Dosya | İçerik |
| --- | --- |
| `questions.json` | Hazine Yolu soruları: soru, açıklama, üç resimli seçenek (**ilk seçenek doğrudur**, oyun karıştırır) |
| `words.json` | Güzel ve kötü sözler, sır olan / olmayan bilgiler, hafıza kartları |
| `tips.json` | Çıkartma öğütleri (her oyuna üç tane) |
| `lines.json` | Anlatıcının yönergeleri |

Her metnin sesi `assets/voice/<anahtar>.ogg` dosyasıdır. Kendi seslendirmenizi kullanmak için aynı adla kayıt koymak
yeterlidir. Otomatik seslendirmeyi yenilemek için `art_src/build_voice.py` kullanılır; ardından içerik denetimini
çalıştırın, eksik ses, simge ya da çıkartma varsa söyler.

## Denetimler

Oyunun tamamını ekransız, kendi kendine oynayan deneme (bütün oyunlar, zorluk 1, 3 ve 5; doğru ve sakar oyuncu).
Doğru oyuncu gerçek dokunma olayları gönderir; 3 ve 5'te bir baş parmak da ekranın kenarında durur. Deneme ayrıca
kameranın sıçramadığına ve oyun sürerken hazırlanmamış bir malzemenin ilk kez çizilmediğine (telefonda takılma) bakar:

```bash
godot --headless --path godot --fixed-fps 30 -s res://tests/smoke.gd
```

Uzun telefon ekranı (1560x720) yerine tablet oranında:

```bash
godot --headless --path godot --fixed-fps 30 -s res://tests/smoke.gd -- screen=1024x768
```

İçerik denetimi:

```bash
godot --headless --path godot -s res://tests/content.gd
```

## Klasör yapısı

```
scenes/main.tscn     Kök sahne (scripts/screens/main.gd: ekran akışı ve geçişler)
scripts/autoload/    Progress (yıldız, zorluk, şapka, çıkartma), Quality (görüntü, ses ayarları), Sound (müzik,
                     efekt, titreşim), Voice (anlatıcı), Assets (model, malzeme), Fingers (parmak sırası)
scripts/core/        Oyun kataloğu, içerik, renk paleti, şapkalar, çentik payı
scripts/games/       Level (ortak iskelet) ve on dört oyun
scripts/screens/     Açılış, gezegen, dolap, çıkartmalar, mola, duraklatma, ebeveyn köşesi, geçiş perdesi
scripts/ui/          Oyuncak düğme ve paneller, yıldız yolu, sonuç kartı, oyun seçici
scripts/world/       Kahraman, arkadaşlar, cihazlar, kamera, ışık, parçacıklar, dekor
shaders/             Su, gökyüzü, zemin, kumaş, yaprak, yüz ekranı, dans pisti, aynalı top, konfeti, geçiş perdesi,
                     buzlu cam, ışık sütunu
data/                Sorular, sözler, öğütler, anlatıcı metinleri
assets/              Modeller, resimler, müzik, efekt, anlatıcı sesleri, yazı tipi
tests/               Baştan sona deneme ve içerik denetimi
art_src/             Modelleri, resimleri, müziği ve sesleri üreten betikler (oyuna girmez)
```

Yeni oyun eklemek: `Level`'dan türeyen bir betik yazın, `scripts/core/game_info.gd` içindeki `ORDER`, `INFO` ve
`create()` bölümlerine ekleyin, `tips.json`'a üç öğüt, `lines.json`'a `<oyun>_intro` cümlesini yazın. İlk girişte açılan
öğreticinin adımları `scripts/core/how_to.gd` içindedir; her adımın `<oyun>_how_<sıra>` cümlesi olmalıdır. Oyun sürerken
kurulan özel malzemeleri `later_paints()` ile bildirin; perde kapalıyken derlenir, oyun ortasında takılmaz.

Yeni model eklemek: yüzü olan ya da yakından görünen modelin adını `scripts/autoload/assets.gd` içindeki `DETAILED`
listesine ekleyin; yoksa motor onu telefonda sadeleştirir ve yuvarlakları köşeli görünür. Asılı kumaşlar `drape`, dik
ışığın altında duran parlak ve dik gövdeler `shine` malzemesini kullanır: ikisi de gölge almaz, kendi gölgelerinin
kenarı yırtık görünmez. Dekorlar yere değmelidir; deneme havada duran bir süs bulursa hata verir.

## Görsel, müzik ve sesleri yeniden üretme

Python 3.13 ortamında `bpy`, `numpy` ve `Pillow`; müzik ve ses için ayrıca `ffmpeg`, yazı tipi için `fonttools` ve
`skia-pathops`, logo için `scipy` ve `contourpy` gerekir. Komutlar `art_src` içinde çalıştırılır:

| Ne? | Komut |
| --- | --- |
| Bütün modeller | `python build.py` |
| Birkaç model | `python build.py hero_a chest` |
| Kart ve arayüz resimleri | `python build_images.py` |
| Ses efektleri | `python build_audio.py` |
| Müzikler | `python build_music.py` |
| Anlatıcı | `python build_voice.py --voice <piper modeli>.onnx` |
| Yazı tipleri (harfler içe aktarılırken hazırlanır) | `python build_fonts.py` |
| Kahraman yüzleri | `godot --path .. -s res://art_src/render_avatars.gd` |
| Simge, açılış, yapboz resimleri | `godot --path .. -s res://art_src/render_brand.gd -- icon splash puzzles` |

Ardından bir kez `godot --headless --path godot --import` çalıştırın.

Noirlang logosunun aslı `art_src/noirlang_logo.png` dosyasıdır; `brand.py` ondan 3B modeli ve arayüzdeki çıkartmayı
üretir. Logo değişirse bu dosyayı değiştirip `python brand.py`, `python build.py noirlang_logo` ve `render_brand.gd -- splash`
komutlarını çalıştırın.

## Kayıt ve gizlilik

İlerleme `user://ilerleme.json`, ayarlar `user://options.cfg` dosyasındadır; ikisi de yalnızca cihazda durur
(Android'in bulut yedeği de kapalıdır).
Bozuk ya da eski kayıt oyunu durdurmaz, okunabilen kısmı kullanılır.

Kaynak ve lisans notları: `assets/images/SOURCES.md`, `assets/audio/SOURCES.md`, `assets/voice/SOURCES.md`,
`assets/fonts/Baloo2-OFL.txt`. Mağazada yayımlamadan önce **anlatıcı sesinin** notunu okuyun.
