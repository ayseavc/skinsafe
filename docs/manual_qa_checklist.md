# SkinSafe v1.0.0 — Fiziksel Cihaz Manuel QA Kontrol Listesi

Bu liste, `skinsafe-release-apk` artifact'ının fiziksel Android (ve derlenirse iOS) cihazında `v1.0.0` etiketi öncesinde doğrulanması için hazırlanmıştır.

---

## 1. Kurulum, Kimlik ve Başlangıç
- [ ] APK cihaza sorunsuz kuruluyor ve uygulama çökmeden açılıyor.
- [ ] Ana ekranda ve uygulama bilgilerinde görünen ad **`SkinSafe`**.
- [ ] Uygulama sürümü **`1.0.0` (build `1`)** olarak görünüyor.
- [ ] Adaçayı yeşili `SkinSafeTheme` renkleri, tipografi ve alt navigasyon (`Ana Sayfa`, `Tara`, `Takvim`, `Profil`) düzgün hizalanmış; taşma (`overflow`) yok.

## 2. Onboarding ve Profil Kalıcılığı
- [ ] İlk açılışta 4 adımlı Onboarding açılıyor.
- [ ] İsim, cilt tipi, hassasiyet düzeyi ve alerjen (standart + özel) seçimleri tamamlanınca Ana Sayfa'daki rozetler doğru güncelleniyor.
- [ ] Uygulama tamamen kapatılıp yeniden açıldığında Onboarding tekrar çıkmıyor ve profil bilgileri korunuyor.
- [ ] `Profil` sekmesinde değişiklik yapıp kaydedince `Ana Sayfa`, `İçerik Sözlüğü` ve `Önerilen Ürünler` aynı oturumda güncelleniyor.

## 3. Kamera, Barkod ve Manuel INCI Analizi
- [ ] `Tara` sekmesine ilk geçişte kamera izni istemi Türkçe açıklama ile görünüyor.
- [ ] İzin reddedildiğinde uygulama çökmüyor; kullanıcı dostu uyarı ve elle barkod / manuel INCI seçeneği sunuluyor.
- [ ] İzin verildiğinde kamera önizlemesi açılıyor, flaş düğmesi çalışıyor ve gerçek ürün barkodu okunabiliyor.
- [ ] Demo/katalog ürünü (ör. `8680125456769`) hızlıca analiz ekranını açıyor.
- [ ] İnternet bağlantısı açıkken yerel katalogda olmayan gerçek bir kozmetik barkod Open Beauty Facts üzerinden sorgulanabiliyor.
- [ ] Katalogda/API'de bulunamayan barkodda `Manuel İçerik Analizi` ekranı barkod dolu olarak açılıyor; ham INCI metni yapıştırılıp analiz tamamlanabiliyor.
- [ ] İnternet bağlantısı kapalıyken ağ hatası zarif bir mesajla gösteriliyor; uygulama donmuyor.

## 4. Ürün ve İçerik Analizi
- [ ] Uyumluluk skoru (`0–100`), durum rozeti (`Uygun` / `Dikkatli Kullan` / `Uygun Değil`) ve uyum çubukları net görünüyor.
- [ ] Profil alerjeni içeren ürünlerde kırmızı uyarı kutusu görünüyor ve alerjen içeren ürün `Uygun` bandına çıkmıyor.
- [ ] Sözlükte tanınmayan bileşenler `Bilinmeyen` sayısıyla şeffaf biçimde listeleniyor.
- [ ] `İçeriği İncele` ekranında filtre chip'leri (`Tümü`, `Güvenli`, `Dikkat`, `Riskli`, `Bilinmeyen`) çalışıyor ve kartlara dokununca Türkçe açıklamalar açılıyor.
- [ ] `Ürünlerime Ekle` bottom-sheet'inden PAO seçip kaydedince ürün `Takvim` sekmesinde anında görünüyor.

## 5. Son Kullanım Takibi (`Ürün Takvimi`)
- [ ] Boş durumda `Ürün Ekle`, `Barkod Tara` ve `Örnek Ürünleri Yükle` aksiyonları görünüyor.
- [ ] `Örnek Ürünleri Yükle` tıklandığında 3 örnek ürün (`Güvenli`, `Yaklaşıyor`, `Süresi Doldu`) yükleniyor ve üstte uyarı bandı beliriyor.
- [ ] Hatırlatma eşiği (`7 Gün` / `15 Gün` / `30 Gün`) değiştirildiğinde ürün sınıflaması ve uyarı bandı anında güncelleniyor; uygulama yeniden başlatılınca tercih korunuyor.
- [ ] Manuel ve katalogdan yeni ürün ekleme, açılış tarihi / PAO / doğrudan SKT seçimi, düzenleme ve onaylı silme kalıcı çalışıyor.
- [ ] Ürün kartına dokununca açılan `SKT Detayı` ekranında saniye bazlı geri sayım düzgün ilerliyor; süresi dolmuş üründe eksi değer yerine `00:00:00:00` ve `Süresi Doldu` görünüyor.

## 6. Türkçe INCI Sözlüğü
- [ ] Türkçe büyük/küçük harf ve aksan duyarsız arama (`niasinamid`, `NİASİNAMİD`, `parfum`) ile alias/parantez içi arama (`Vitamin B3`, `Aqua (Water)`) doğru sonuç dönüyor.
- [ ] Güvenlik filtresi (`Tümü`, `Güvenli`, `Dikkat`, `Riskli`) ve boş arama sonucu sıfırlama (`Filtreyi Temizle`) çalışıyor.
- [ ] Profildeki alerjenlerle eşleşen maddelerde `Profilinde Alerjen` rozeti görünüyor.
- [ ] İçeriğe dokununca detay sheet'i (`INCI`, görev, açıklama, komedojenik derece `/ 5`, alternatif isimler, faydalı/kaçınılacak cilt tipleri ve alerjen grupları) eksiksiz açılıyor.

## 7. Dinamik Önerilen Ürünler
- [ ] Açılışta tüm katalog ürünleri uyumluluk skoruna göre yüksekten düşüğe sıralanıyor.
- [ ] `Sadece Cildime Uygunlar` anahtarı açıldığında yalnızca alerjen uyarısı olmayan ve skoru `>= 75` ürünler kalıyor.
- [ ] Kategori filtreleri ve ürün/marka araması doğru çalışıyor.
- [ ] Bir ürüne dokununca `Ürün Analizi` doğru ürün ve skorla açılıyor.

## 8. `v1.0.0` Yayın Öncesi Onay
- [ ] Yukarıdaki tüm kritik maddeler en az bir fiziksel cihazda doğrulandı.
- [ ] Bilinen engelleyici (blocker/crash) hata bulunmuyor.
- [ ] Onay sonrası `git tag -a v1.0.0 -m "SkinSafe v1.0.0" && git push origin v1.0.0` ile otomatik GitHub Release yayını başlatılabilir.
