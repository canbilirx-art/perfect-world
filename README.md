# Perfect World

Android 11+ hedefli, Godot 4 ile geliştirilen açık kaynaklı mobil açık dünya keşif oyunu. Bu depo, telefonda oynanabilen ve genişletilebilir bir başlangıç projesi sunar; tamamlanmış bir AAA oyun değildir.

## Özellikler

- Kodla oluşturulan, engebeli ada arazisi; su, ağaçlar ve keşif işaretleri
- Yürüyüş, zıplama ve üç işaret noktasını keşfetme hedefi; her nokta keşifte kaydedilen bir kontrol noktasıdır
- Shift veya ekrandaki Koş düğmesiyle hızlanma; koşma enerjisi zamanla tükenir ve dinlenirken yenilenir
- En yakın keşfedilmemiş ışığa yön ve mesafeyi gösteren pusula
- Ada haritası: oyuncu konumu ve bulunan/hedef keşif noktaları
- Geçişli 8 dakikalık gündüz/gece döngüsü ve oyun içi saat
- Keşif ilerlemesi ve oyuncu konumu otomatik kaydedilir; duraklatma menüsünden elle de kayıt alınabilir
- Keşif tamamlanınca oyun içi tamamlanma durumu gösterilir
- Masaüstü ve mobil için duraklatma menüsü
- Masaüstünde WASD/ok tuşları ve fare; dokunmatik cihazlarda ekrandaki yön tuşları ve sağ tarafta kaydırarak kamera kontrolü
- Android için hafif GL Compatibility görüntüleyicisi ve ARM64/ARMv7 dışa aktarma ayarları
- Harici varlık veya eklenti gerektirmez

## Çalıştırma

1. Godot 4.3 veya üstü ile projeyi açın (`project.godot`).
2. F6 yerine F5 ile ana sahneyi çalıştırın.
3. Masaüstü: WASD/ok tuşlarıyla yürü, Shift ile koş, fareyi yakalamak için tıkla, Space ile zıpla, M ile haritayı aç/kapat, Esc ile haritayı kapat veya oyunu duraklat.
4. Mobil: sol alttaki oklar hareket, sağ alttaki Zıpla ve Koş düğmeleri, ekranın sağ yarısında kaydırma kamera kontrolüdür. Sağ üstteki Harita ve Duraklat düğmelerini kullan.
5. Keşif ilerlemesi `user://savegame.json` konumuna yaklaşık 20 saniyede bir, keşif noktası bulunduğunda, uygulama arka plana geçtiğinde ve menüden elle kaydeder.

## Android 11+ derleme

`export_presets.cfg`, minimum Android API seviyesini 30 (Android 11) ve hedef API seviyesini 35 olarak ayarlar. Godot'un Android export şablonlarını ve Android SDK/JDK kurup yolları Editor Settings içinden tanımlayın; ardından Project > Export menüsündeki `Android` preset'inden APK/AAB dışa aktarın.

GitHub Actions içindeki `Android APK` iş akışı, APK'yı 30 günlük build artifact'i olarak üretir. `v*` biçiminde bir tag gönderildiğinde aynı APK ayrıca GitHub Release'e eklenir. Bu otomatik APK hata ayıklama anahtarıyla imzalanır; Play Store yayını için kendi release keystore'unuzla imzalayın ve keystore'u depoya koymayın.

Gerçek Android cihazlarda test edin; cihaz/GPU farklılıkları nedeniyle Android 11 uyumluluğu yalnızca hedef ayarıyla garanti edilemez. Oyun henüz Play Store üretim sertifikası veya performans garantisi sunmaz.

## Lisans

Kod ve proje dosyaları MIT lisanslıdır. Katkılar için [CONTRIBUTING.md](CONTRIBUTING.md) yönergelerini izleyin.
