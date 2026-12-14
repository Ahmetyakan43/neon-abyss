# NEON ABYSS

Neon twin-stick roguelite nişancı. Telefonda tek başparmakla oynanır; telefonu **yatay** tutmak en rahatı.

## Android'e kurulum (önerilen)

1. Telefonda şu bağlantıyı aç: <https://github.com/Ahmetyakan43/neon-abyss/releases/latest/download/neon-abyss.apk>
2. İndirilen `neon-abyss.apk` dosyasına dokun. İlk seferde tarayıcıya **"bilinmeyen kaynaklardan yükle"** izni vermen istenir.
3. Play Protect uyarırsa **"Yine de yükle"** de (uygulama Google Play'de değil, bu yüzden uyarır).
4. Açılışta Android bir kez "Tam ekran görüntüleniyor" der: **Anladım**.

Sonraki sürümler aynı anahtarla imzalanır; eskisinin **üstüne** kurulur, ilerlemen silinmez.

Uygulama internetsiz de çalışır (yazı tipi dahil her şey içinde).

## Tarayıcıdan oynamak

<https://ahmetyakan43.github.io/neon-abyss/>

- Android (Chrome): menüdeki **Uygulama Olarak Kur** düğmesi
- iPhone (Safari): Paylaş → Ana Ekrana Ekle

## Kontroller (dokunmatik)

- Sol başparmak: ekranın sol yarısında sürükle = hareket (hareket çubuğu parmağının altında açılır)
- Ateş otomatik; en yakın düşmana nişan alır
- **DASH** ve **ULTİ** düğmeleri sağ altta
- **Geri tuşu / hareketi**: oyunda duraklatır, duraklatmada devam ettirir, menüde iki kez basınca çıkar

## Geliştirme notları

- `index.html`: tek dosyalık oyun (web sürümü)
- `.github/workflows/apk.yml`: Capacitor ile APK derler, imzalar, Releases'e koyar (elle çalışır)
- `.github/workflows/smoke.yml`: APK'yı sanal Android telefonda bastan sona dener (kurulum/güncelleme, çevrimdışı açılış, menüler, oyun, geri tuşu, ana ekrana çıkış/dönüş) ve ekran görüntülerini kaydeder
- Yazı tipi: Chakra Petch (SIL Open Font License 1.1), APK içine gömülüdür
