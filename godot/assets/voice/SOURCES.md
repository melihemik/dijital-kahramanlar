# Anlatıcının sesi

Buradaki 332 cümle `art_src/build_voice.py` ile üretildi. Metinler `data/*.json` içindedir;
dosya adı cümlenin anahtarıdır.

- Ses modeli: Piper, `tr_TR-fettah-medium`. Üretilen ses 4 yarım ton tizleştirilir.
- Modelin kartı: veri kümesi https://github.com/NabuCasa/voice-datasets, lisansı CC0;
  model, ABD İngilizcesi "lessac" sesinden ince ayarla eğitilmiştir.
- **Mağazada yayımlamadan önce:** "lessac" sesinin veri kümesinin kendi kullanım koşulları vardır.
  Ticari yayında tamamen rahat olmak için cümleleri kendiniz seslendirebilirsiniz.

## Kendi seslendirmenizi koymak

Aynı adla bir `.ogg` dosyası koymanız yeterlidir; oyun başka bir ayar istemez.
`tests/content.gd` eksik ya da boş sesi söyler.
