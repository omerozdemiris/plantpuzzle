# Batonela: Tasarım Rehberi (design.md)

## 1. Tasarım İlkesi

Batonela bir bulmaca oyunu ama bir müze salonu gibi hissettirmeli. Ekranlar sakin, boş alanı bol ve sessiz olmalı. Her öğe bir eser gibi sunulmalı: bol nefes alan bir zemin, net bir etiket ve tek bir odak noktası.

Üç kelimeyle özet: **sakin, net, zarif.**

Kaçınılacaklar: gölgeli kartlar, parlak gradyanlar, yuvarlak balonlu butonlar, yoğun animasyonlar, kalabalık ikonlar.

## 2. Renk Paleti

Uygulama ikonundaki mercan çiçek ve adaçayı yeşili yapraklar temel alındı. Zemin beyaz ve krem tonlarında tutuldu.

| Token           | Hex     | Kullanım                               |
| --------------- | ------- | -------------------------------------- |
| `paper`         | #FBF8F1 | Ana arka plan, ekranların zemini       |
| `paper-deep`    | #F3EEE4 | İkincil yüzey, bölüm önizleme zemini   |
| `ivory`         | #FFFEFA | Oyun tuvali (canvas) zemini            |
| `ink`           | #2E2A27 | Birincil metin, başlıklar              |
| `ink-soft`      | #6B645D | İkincil metin, etiket açıklamaları     |
| `hairline`      | #DCD5C9 | İnce çizgiler ve ayırıcılar            |
| `coral`         | #E0605A | Birincil vurgu, ikon çiçeği, ana buton |
| `coral-pressed` | #C44F4A | Butona basılı durum                    |
| `sage`          | #A9B89B | İkincil vurgu, tamamlanma göstergeleri |
| `sage-deep`     | #6F8064 | Yeşil metin ve ikon detayları          |

Kurallar:

- Mercan renk ekranda aynı anda en fazla bir öğeyi vurgulamalı.
- Metin her zaman `ink` ya da `ink-soft` üzerinde okunmalı. Mercan yalnızca büyük başlık ya da buton için kullanılmalı.
- Saf beyaz (#FFFFFF) yerine `paper` ve `ivory` tercih edilmeli.

## 3. Tipografi

Müze etiketi hissi için serif başlık, arayüz metinleri için sade bir sans-serif kullanılır. İkisi de Türkçe karakterleri (ğ, ş, ı, İ, ö, ü, ç) desteklemelidir.

**Başlık fontu:** Cormorant Garamond (SemiBold ve Italic)

- Ana başlıklar, bölüm adları, splash altındaki isim
- Müze etiketi gibi kullanılır

**Gövde ve arayüz fontu:** Inter (Regular, Medium)

- Butonlar, açıklamalar, ayarlar, liderlik tablosu
- Alternatif: DM Sans

**iOS sistem karşılıkları (ihtiyaç halinde):** New York (serif) ve SF Pro (sans)

Ölçekler (pt, Dynamic Type ile uyumlu):

| Rol                   | Font               | Boyut | Ağırlık                              |
| --------------------- | ------------------ | ----- | ------------------------------------ |
| Splash / Büyük başlık | Cormorant Garamond | 40    | SemiBold                             |
| Ekran başlığı         | Cormorant Garamond | 28    | SemiBold                             |
| Bölüm adı             | Cormorant Garamond | 22    | Italic                               |
| Buton metni           | Inter              | 16    | Medium                               |
| Gövde metni           | Inter              | 15    | Regular                              |
| Etiket (label)        | Inter              | 12    | Medium, büyük harf, 0.8 harf aralığı |

Metin rengi her zaman `ink`. Etiketler `ink-soft`.

## 4. Şekil, Köşe ve Çizgi

Uygulamanın dili keskin ve düzenlidir. Köşeler neredeyse düz, çizgiler ince.

- **Köşe yarıçapı:** Butonlar ve kartlar 2 pt. Yuvarlak buton yok, tam yuvarlak yalnızca çiçek ikonunda ve tamamlanmış bölüm rozetinde kullanılır.
- **Çizgi kalınlığı:** 0.5 pt ya da 1 pt. `hairline` rengi.
- **Dolgu:** Kartlarda gölge yok. Yüzey ayrımı yalnızca `paper` ve `paper-deep` farkıyla ve ince çizgiyle sağlanır.
- **Dikey ritim:** İçerik kenarları 24 pt boşlukla hizalanır, bölümler arası 32 pt.

## 5. Butonlar

**Birincil buton**

- Dolgu: `coral`, metin: `paper`
- Yükseklik: 52 pt, tam genişlik ya da 240 pt
- Köşe: 2 pt
- Basılı: `coral-pressed`, hafif ölçek 0.98

**İkincil buton**

- Dolgu yok, 1 pt `ink` çerçeve
- Metin: `ink`
- Basılı: `paper-deep` dolgu

**Metin butonu**

- Yalnızca alt bağlantılar için (Satın alımları geri yükle, Ayarlar)
- Altı çizili, `ink-soft`

**Kilitli grup butonu**

- İkincil buton stili, sağda küçük bir kilit ikonu
- Fiyat yalnızca bir kez, sade şekilde gösterilir

Dokunma alanı her zaman en az 44 x 44 pt.

## 6. Menü ve Geçişler

Geçişler yumuşak ve ağır olmalı. Hızlı kaydırma ya da zıplama yok.

- **Ekranlar arası:** Çapraz solma (crossfade), 350 ms, `easeInOut`
- **Bölüm açma:** Önizleme kartı yerinden büyüyerek oyun tuvaline geçer, 450 ms, yavaş başlayıp yavaş biten eğri
- **Liste kaydırma:** Standart iOS kaydırma hissi, ama içerik ani değil, yumuşak gelir
- **Buton geri bildirimi:** Yalnızca görsel, 120 ms renk ve ölçek değişimi. Titreşim (haptic) kullanılmaz.
- **Animasyon azaltma:** Sistem "Hareketi Azalt" açıksa çapraz solma dışındaki tüm geçişler kaldırılır.

## 7. Bölüm Önizlemeleri (Müze Etiketi)

Her bölüm bir tablo gibi sunulur. Görsel çerçevesiz, sayfa üzerinde durur. Altında müze etiketi gibi bilgi bulunur.

Yapı (yukarıdan aşağıya):

1. Çiçek önizlemesi: 4:5 oran, `paper-deep` zemin üzerinde, köşeleri 2 pt
2. Etiket satırı: Küçük büyük harf, örn. `BAHAR ÇİÇEKLERİ · 03`
3. Bölüm adı: Cormorant Garamond Italic, örn. _Sümbül_
4. Durum: Tamamlandı ise ince `sage` çizgi ve küçük "Tamamlandı" yazısı, kilitli ise kilit ikonu

Kilitli bölümde önizleme görseli soluk (opaklık 0.35) gösterilir ama tam gizlenmez. Böylece koleksiyonun bütünü görünür.

Bölüm listesi yatay ya da dikey olabilir. Dikeyde aralarında 1 pt `hairline` çizgi bulunur.

## 8. Oynanış Ekranı (Sergi Salonu)

- **Zemin:** `ivory`, düz renk. Doku ya da desen yok.
- **Üst şerit:** Sol üstte geri oku, ortada bölüm adı (Cormorant Italic, 20 pt), sağda ilerleme (örn. "4 / 9").
- **Tuval:** Ekranın en geniş kısmı. Parçalar kenardan en az 16 pt uzakta.
- **Parça kenarları:** İnce `hairline` ayrım çizgisi, birleşince kaybolur.
- **Kart çevirme:** Alt sağda küçük, ikincil buton. Açıldığında arka yüz `paper` ve botanik metin Cormorant Garamond 18 pt ile okunur.
- **Tamamlanma:** Çiçek tamamlandığında tuvalin altında kısa bir etiket belirir: bölüm adı ve "Tamamlandı." Ekran dışında ses ya da uyarı yoktur, yalnızca oyun içi akor geri bildirimi çalar.

Oynanış sırasında ekranda sayaç, puan ya da kırmızı uyarı yoktur.

## 9. Ayarlar ve Yardımcı Ekranlar

- Liste düzeninde, her satır 52 pt yüksekliğinde, altında `hairline`
- Satırlar: Dil, Ses, Satın alımları geri yükle, Game Center, Hakkında
- Açma-kapama anahtarları iOS standardında, ama renk `coral` (açık) ve `hairline` (kapalı)

## 10. İkon ve Splash İlişkisi

- Uygulama ikonu: Mercan beş taçyapraklı çiçek, adaçayı yeşili iki yaprak, krem zemin.
- Splash ekranı ikonla aynı renk ailesinde olmalı. İkon ekranın ortasında, yaklaşık ekran genişliğinin %40'ı kadar.
- Splash altında "Batonela" yazısı Cormorant Garamond SemiBold, 40 pt, `ink`.
- Splash süresi kısa: 1.5 ile 2 saniye. Ardından çapraz solma ile ana menüye geçilir.
- Splash'te animasyon yalnızca çiçeğin yavaşça belirmesi (opaklık 0 → 1, 800 ms).

## 11. Erişilebilirlik

- Metin ve zemin kontrastı en az 4.5:1 (WCAG AA). `ink` / `paper` çifti bu şartı karşılar. `coral` üzerinde metin yalnızca büyük yazıda kullanılır ve `paper` ile birlikte olmalıdır.
- Dynamic Type desteklenir.
- VoiceOver etiketleri: "Bölüm 3, Nergis, tamamlandı" gibi açık.
- Renk tek başına bilgi taşımaz: tamamlanma hem çizgi hem metinle belirtilir.

## 12. Yapmadıklarımız

- Karanlık mod bu sürümde yok. Krem ve beyaz tema tek tema olarak tasarlandı.
- Yuvarlak balon butonlar, gölgeli kartlar ve neon vurgular kullanılmaz.
- Oynanışta hiçbir pop-up, toast ya da titreşim yoktur.
