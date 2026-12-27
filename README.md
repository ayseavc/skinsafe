# SkinSafe — Cilt Analizi Akıllı Asistanı

**SkinSafe**, kullanıcıların kozmetik ürün barkodlarını tarayarak veya INCI içerik listesini yapıştırarak kişiselleştirilmiş cilt uyumluluk analizi yapmalarını, alerjen risklerini görmelerini ve açtıkları ürünlerin son kullanım tarihlerini (SKT/PAO) takip etmelerini sağlayan Flutter mobil uygulamasıdır.

**Sürüm:** `1.0.0+1`

---

## Özellikler ve Ekranlar

- **Onboarding (4 Adım):** İsim, cilt tipi, hassasiyet düzeyi ve alerji profili kurulumu (atlama / varsayılan profil seçeneği dahil).
- **Kişiselleştirilmiş Ana Sayfa:** Aktif cilt profili rozetleri, 6 hızlı işlem kartı ve son tarama geçmişi özeti.
- **Barkod Tarayıcı & Hibrit Katalog (`ScannerScreen`):** `mobile_scanner` ile kamera üzerinden canlı barkod okuma, flaş kontrolü, elle barkod girişi ve katalog öncelik sırası (yerel seed → opsiyonel Supabase → canlı Open Beauty Facts API).
- **Manuel INCI Analizi (`ManualInciScreen`):** Katalogda bulunamayan ürünler için doğrudan içerik listesi yapıştırarak analiz yapma.
- **Ürün ve İçerik Analizi (`ProductAnalysisScreen` & `IngredientAnalysisScreen`):** `0–100` uyumluluk skoru, cilt tipi ve hassasiyet uyum göstergeleri, profil alerjen uyarıları, güvenli/dikkat/riskli/bilinmeyen filtreli içerik listesi ve tek tıkla SKT takibine ekleme.
- **Son Kullanım Takibi (`ExpiryScreen` & `TrackedProductDetailScreen`):** Uygulama içi yaklaşan SKT uyarı bandı, kalıcı hatırlatma eşiği (`7 / 15 / 30 gün`), boş durumda isteğe bağlı örnek ürün yükleme, PAO (`6 / 12 / 24 Ay`) veya doğrudan SKT girişi, düzenleme/silme ve saniye bazlı canlı geri sayım.
- **Türkçe INCI İçerik Sözlüğü (`DictionaryScreen`):** 72 içerikli sözlükte Türkçe büyük/küçük harf ve aksan duyarsız + alias/parantez içi arama, güvenlik filtresi, `Profilinde Alerjen` rozeti ve kapsamlı içerik detay sheet'i.
- **Dinamik Önerilen Ürünler (`RecommendationsScreen`):** Aktif cilt profiline göre canlı skorlanan 45 ürünlük katalog, `"Sadece Cildime Uygunlar"` anahtarı (alerjen uyarısı yok ve skor `>= 75`), dinamik kategori filtreleri ve arama.
- **Profil / Alerji Profilim (`ProfileScreen`):** Cilt tipi, hassasiyet düzeyi, standart ve özel alerjenleri düzenleme ve yerel kalıcılık.

---

## Mimari Özeti

```text
lib/
├── app/         # Uygulama kabuğu (4 sekmeli AppShell ve tema/yönlendirme)
├── core/        # Sabitler, adaçayı yeşili SkinSafeTheme, clockProvider, SupabaseConfig
├── domain/      # Modeller, InciParser, SkinAnalysisEngine, HybridProductLookupService
├── data/        # Seed sözlük (72) & katalog (45), yerel SharedPreferences repository'leri,
│                # OpenBeautyFactsClient ve opsiyonel SupabaseProductDataSource
└── features/    # onboarding, home, scanner, analysis, expiry, dictionary,
                 # recommendations ve profile ekranları/kontrolcüleri
```

- **Durum Yönetimi:** `flutter_riverpod` (`Notifier` / `AsyncNotifier` + test edilebilir `clockProvider` ve repository override'ları).
- **Veri Katmanı:** Varsayılan olarak çevrimdışı öncelikli `SharedPreferences` + canlı Open Beauty Facts API ile çalışır. `SupabaseConfig` ve `supabase/migrations/001_initial_schema.sql` opsiyonel bulut kurulumu için hazır bırakılmıştır.

---

## Yerel Kurulum ve Geliştirme Komutları

```bash
# Bağımlılıkları yükle
flutter pub get

# Kod formatlama kontrolü (ve otomatik düzeltme)
dart format --output=none --set-exit-if-changed .
dart format lib test

# Statik analiz
flutter analyze

# Tüm testleri çalıştır (birim, widget ve uçtan uca akış testleri)
flutter test

# Uygulamayı çalıştır (yerel depolama + canlı Open Beauty Facts)
flutter run
```

### Opsiyonel Supabase ile Çalıştırma

Uygulama Supabase yapılandırması olmadan tam işlevsel çalışır. İleride kendi Supabase projenize bağlamak için:

1. `supabase/migrations/001_initial_schema.sql` dosyasını Supabase SQL Editor üzerinde çalıştırın.
2. Gizli anahtarları koda veya repoya yazmadan derleme zamanı parametreleriyle iletin:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<proje-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-veya-publishable-key>
```

---

## CI/CD ve Sürüm Süreci

- **CI (`.github/workflows/ci.yml`):** `main` branch'ine açılan PR'larda ve push'larda `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze` ve `flutter test` adımlarını çalıştırır (`actions/checkout@v7`, Node 24 uyumlu).
- **Release APK (`.github/workflows/release-apk.yml`):** `main` push'larında, `v*` tag'lerinde ve `workflow_dispatch` ile release APK derler ve `skinsafe-release-apk` artifact'ı olarak yükler (`actions/checkout@v7`, `actions/setup-java@v6`, `actions/upload-artifact@v7`, `softprops/action-gh-release@v3`). `v*` etiketlerinde otomatik GitHub Release oluşturur.

---

## Fiziksel Cihaz Testi (QA)

Release APK'yı fiziksel cihazda doğrulamak için [docs/manual_qa_checklist.md](docs/manual_qa_checklist.md) kontrol listesini kullanın.
