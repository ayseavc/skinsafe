# AGENTS.md

Bu repo üzerinde çalışan tüm geliştiriciler ve AI ajanları aşağıdaki kurallara uymalıdır:

1. **GitHub Hesabı Doğrulama:** Her Git/GitHub işleminden önce `gh auth status` ile aktif hesabın `ayseavc` olduğunu doğrula.
2. **Yerel Git İzolasyonu:** Global git config ayarlarını (`git config --global`) kesinlikle değiştirme; kimlik (`user.name`, `user.email`) ve kimlik doğrulama ayarlarını sadece `--local` olarak bu repo içinde tut.
3. **Branch Politikası:** `main` branch'ine doğrudan push yapma; her görev için `feat/...`, `fix/...`, `chore/...` branch'i aç.
4. **Commit Öncesi Kalite Kontrolü:** Commit öncesi `dart format --output=none --set-exit-if-changed .`, `flutter analyze` ve `flutter test` komutlarının hatasız geçtiğini doğrula.
5. **PR ve Merge Akışı:** Her işi `gh pr create` ile PR olarak aç, `gh pr checks --watch` ile CI'ın yeşil geçmesini bekle, geçince `gh pr merge --squash --delete-branch` ile merge et ve yerel `main`'i güncelle.
