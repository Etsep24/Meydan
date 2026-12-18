# Meydan Türkiye — iPhone (SwiftUI) Sürümü

Bu klasör, **Meydan Türkiye** uygulamasının iPhone (`iOS 17.0+`, SwiftUI) için birebir uyarlanmış Xcode projesini içerir.

## Ortak Özellikler
- **Supabase Canlı Senkronizasyon:** Android uygulamasıyla aynı Supabase veritabanını, oturum açma/kayıt akışını, gönderileri, yorumları, sohbetleri ve yönetici yetkilerini kullanır.
- **Resmi Yönetici (`@meydantr`):** 10 yapraklı modern mavi/altın tik rozeti, gönderi silme/sabitleme ve Yönetim Paneli dahildir.
- **Sohbet, Fotoğraf/Video & Arama:** Deterministik `conv_{min}_{max}` sohbet odaları, fotoğraf/video paylaşımı ve `AVCaptureSession` destekli ön/arka kameralı sesli/görüntülü arama ekranı.
- **Tam Ekran Dikey Reels & Yorumlar:** `AVPlayer` ile hız/ses kontrollü dikey video & fotoğraf akışı, gönderi detay/yorum ekranı ve iTunes müzik arama.
- **OAuth Deep Link:** `meydan://oauth/authorize` şeması `Info.plist` içinde tanımlıdır.

## `.ipa` Dosyası Nasıl Üretilir?
Bu proje ortamı **Linux** tabanlı olduğu için doğrudan macOS/Xcode derleyicisi bulunmamaktadır. Gerçek test `.ipa` dosyasını şu iki yoldan biriyle saniyeler içinde alabilirsiniz:

1. **GitHub Actions (Mac gerektirmez, ücretsiz):**
   - Projeyi GitHub'a gönderin (**Actions -> Build Meydan Turkiye iOS IPA**).
   - MacOS sunucusu otomatik derleyip `MeydanTurkiye.ipa` dosyasını indirilebilir artifact olarak verir (AltStore / SideStore / Sideloadly ile iPhone'a kurulabilir).

2. **Mac Bilgisayar Üzerinde:**
   ```bash
   chmod +x ios/build_ipa.sh
   ./ios/build_ipa.sh
   ```
   Çıktı dosyası doğrudan `ios/MeydanTurkiye.ipa` olarak oluşturulur veya `ios/MeydanTurkiye.xcodeproj` dosyasını Xcode ile açıp doğrudan bağlı iPhone'a (`Run`) yükleyebilirsiniz.
