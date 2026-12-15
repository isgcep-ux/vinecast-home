# VineCast Ev Ağı

Ev içi yayın ağı için hazırlanmış paket:
- **X96Q / Android TV (Flutter)**: `vinecast_tv` uygulaması (D-pad odaklı).
- **LG webOS 604 / eski TV / tarayıcı (Web Player)**: `web_player/` klasörü.
- **Kaynak türü**: M3U / M3U8 IPTV listesi (QR kod ile kolay ekleme).

> Bu ortamda Flutter/Android SDK kurulu olmadığı için APK burada derlenmedi. Kaynak kod hazır; derlemeyi kendi makinenizde yapabilirsiniz.

## Mimari (önerilen yol haritası)

1. **Merkez kaynak (tek liste)**
   - M3U listenizi bir URL’de tutun (NAS, ev sunucusu, GitHub gist/raw, bulut).
   - Listedeki akışlar aynı ağdaki cihazlardan erişilebilir olmalı (HTTP/HLS/RTSP kaynağına göre).

2. **X96Q (ana TV kutusu)**
   - Flutter uygulamasıyla listeyi açar.
   - Uygulama M3U URL’yi cihazda saklar, listeyi önbelleğe alır.
   - Kumanda (D-pad) ile kategori/kanal gezilir, OK ile oynatılır.

3. **LG webOS 604 (eski TV, kapalı devre/ikinci ekran)**
   - `web_player/index.html` tarayıcıda açılır.
   - Aynı M3U URL girilir; HLS (.m3u8) için hls.js kullanır.
   - Not: Eski webOS tarayıcısı modern codec’leri sınırlı destekleyebilir. En uyumlu format: **H.264 + AAC, HLS (.m3u8)**.

4. **Telefon/Tablet/PC**
   - Web player aynı ağda açılabilir.
   - M3U URL QR ile paylaşılır: X96Q uygulaması QR üretir/gösterir; telefon QR tarayıp aynı URL’yi alır.

5. **Birbiriyle bağlantılı kullanım**
   - Tüm cihazlar aynı M3U URL’yi kullanır (tek kaynak).
   - Liste güncellenince tüm cihazlar “Yenile” ile güncel listeyi alır.

## X96Q için derleme (Flutter)

```bash
cd vinecast_home
flutter pub get
flutter run -d <android-tv-device-id>
# APK:
flutter build apk --release
```

Çıktı: `build/app/outputs/flutter-apk/app-release.apk`

### Android TV notları
- Manifest’te `LEANBACK_LAUNCHER` ve banner var (TV launcher uyumu).
- D-pad odakları için kartlar/butonlar `Focus` ile vurgulanır.
- `usesCleartextTraffic=true` yerel ağ HTTP akışları için açıldı (gerekirse kapatıp sadece HTTPS kullanın).

## LG webOS 604 / Web Player

```bash
cd web_player
# basit yerel sunucu
python3 -m http.server 8080
```
Sonra TV/tarayıcıdan: `http://<bilgisayar-ip>:8080`

Özellikler:
- M3U URL yapıştırma ve localStorage’a kaydetme
- Kategori filtreleme, kanal listesi
- HLS oynatma (hls.js) + tarayıcı native HLS fallback
- QR üretme (URL paylaşımı)

**CORS uyarısı:** Bazı M3U sunucuları tarayıcıdan erişime (CORS) izin vermez. Bu durumda:
- M3U dosyasını aynı sunucudan servis edin, veya
- X96Q Android uygulamasını kullanın (mobil uygulama CORS kısıtına takılmaz).

## QR ile M3U ekleme

- X96Q uygulamasında **QR Paylaş**: kayıtlı M3U URL’yi QR olarak gösterir.
- **Kaynak Ekle** ekranı: telefonda kamerayla QR tarayıp URL’yi alır, kaydeder.
- Web player’da URL alanına yapıştırınca QR otomatik üretilir.

## M3U örneği

```m3u
#EXTM3U
#EXTINF:-1 tvg-name="TRT 1" tvg-logo="https://..." group-title="Ulusal",TRT 1
https://tv-trt1.medya.trt.com.tr/master.m3u8
```

## Klasörler

```
vinecast_home/
├── lib/                  # Flutter uygulaması (X96Q/Android TV)
│   ├── main.dart
│   ├── models/channel.dart
│   ├── services/m3u_parser.dart
│   ├── services/playlist_store.dart
│   ├── screens/
│   └── widgets/
├── android/              # Android TV manifest/gradle
├── web_player/           # LG webOS / tarayıcı oynatıcı
│   ├── index.html
│   ├── style.css
│   └── app.js
└── pubspec.yaml
```

## Güvenlik / pratik notlar
- Sadece güvendiğiniz M3U kaynaklarını ekleyin.
- Yerel ağda HTTP akışlar şifrelenmez; mümkünse HTTPS/HLS kullanın.
- RTSP akışları web tarayıcıda doğrudan oynatılamaz; X96Q tarafında harici oynatıcı/RTSP destekli player gerekebilir (sonraki adım).
