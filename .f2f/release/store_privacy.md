# Mağaza gizlilik formları — cevap taslağı (tools/release_ready.py)

App Store Connect → App Privacy ve Google Play → Data safety formlarını doldururken. **Kontrol et**: uygulamanın gerçek davranışıyla aynı olmalı.

- Takip (tracking / reklam kimliği): **Hayır**
- Veriler kullanıcıya bağlı (linked): Evet · Amaç: Uygulama işlevselliği · Satılmaz / paylaşılmaz
- Aktarımda şifreleme (HTTPS): Evet · Kullanıcı verisini silme isteği: Evet (uygulama içinden hesap silme)

| Toplanan veri | App Store kategorisi |
|---|---|
| E-posta adresi | Email address |
| Kullanıcı kimliği | User IDs |
| Kullanıcı içeriği (gönderi, mesaj, profil) | Other user-generated content |
| Satın alma geçmişi | Purchase history |
