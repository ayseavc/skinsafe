# SkinSafe Supabase Kurulum Rehberi

SkinSafe, Supabase yapılandırılmadan da yerel seed veritabanı ve Open Beauty Facts API ile eksiksiz çalışır. Bulut senkronizasyonu ve ortak ürün önbelleği için aşağıdaki adımları izleyebilirsin.

## 1. Migration Uygulama

1. [Supabase](https://supabase.com/) üzerinde yeni bir proje oluştur.
2. **SQL Editor** ekranını açıp `supabase/migrations/001_initial_schema.sql` dosyasının içeriğini çalıştır.
   (Alternatif olarak Supabase CLI ile `supabase db push` komutunu kullanabilirsin.)
3. Tüm tablolarda Row Level Security (RLS) otomatik olarak etkinleşir.

## 2. Uygulamayı Supabase ile Çalıştırma

Proje ayarlarından **Project URL** ve **Anon Key** değerlerini alıp uygulamayı `--dart-define` parametreleriyle başlat:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://PROJE-ID.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=SENIN_ANON_KEYIN
```

Release APK derlerken aynı bayrakları kullanabilirsin:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://PROJE-ID.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=SENIN_ANON_KEYIN
```

Bu değerler verilmezse `SupabaseConfig.isConfigured` `false` döner ve uygulama hata vermeden yerel + Open Beauty Facts modunda çalışmaya devam eder.
