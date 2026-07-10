# Nefes Kod

Kişiye özel nefes analizi ve 21 günlük nefes eğitim programı.

## Yapı
- `index.html` — tüm uygulama (anket, analiz, kaynakça, 21 günlük program). Netlify bunu otomatik olarak ana sayfa yapar.
- `supabase/schema.sql` — Supabase veritabanı şeması (auth, anket sonuçları, kayıtlar, ilerleme, kontrol duraklaması ölçümleri).

## Kurulum
1. Supabase projesi oluştur, `supabase/schema.sql` dosyasını SQL Editor'de çalıştır.
2. `index.html` içindeki `SUPABASE_URL` ve `SUPABASE_ANON_KEY` değerlerinin kendi proje bilgilerinle dolu olduğundan emin ol.
3. Netlify'de bu repoyu bağla — build komutu gerekmez, publish directory: `/` (kök dizin).

## Notlar
- Ödeme akışı şu an demo modundadır (gerçek tahsilat yapmaz).
- Gizli/servis anahtarları (`sb_secret_...`) bu repoya asla eklenmemeli.
