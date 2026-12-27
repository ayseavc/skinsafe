# SkinSafe — Cilt Analizi Akıllı Asistanı

**SkinSafe**, Flutter ile geliştirilen bir cilt analizi akıllı asistanı mobil uygulamasıdır.

## Geliştirme Komutları

```bash
# Bağımlılıkları yükle
flutter pub get

# Kod formatlama kontrolü (ve otomatik düzeltme)
dart format --output=none --set-exit-if-changed .
dart format .

# Statik analiz
flutter analyze

# Testleri çalıştır
flutter test

# Uygulamayı çalıştır
flutter run
```

## Branch ve PR Akışı

- `main` branch'ine doğrudan push yapılmaz.
- Her görev için `feat/...`, `fix/...` veya `chore/...` branch'i açılır.
- Tüm değişiklikler Pull Request (PR) ile açılır, GitHub Actions CI kontrolleri yeşil geçtikten sonra `squash` merge edilir.
- Ayrıntılı ajan/geliştirici kuralları için [AGENTS.md](AGENTS.md) dosyasına bakın.

## CI/CD

- **CI (`ci.yml`)**: `main` branch'ine açılan PR'larda ve push'larda `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze` ve `flutter test` adımlarını çalıştırır.
- **Release APK (`release-apk.yml`)**: `main` push'larında, `v*` tag'lerinde ve manuel tetiklemede (`workflow_dispatch`) release APK derler ve `skinsafe-release-apk` artifact'ı olarak yükler. `v*` tag'lerinde otomatik GitHub Release oluşturur.
