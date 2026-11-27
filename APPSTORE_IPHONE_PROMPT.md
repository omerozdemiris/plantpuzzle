# Batonela — App Store iPhone Mağaza Görseli Promptu (Dynamic Island)

> **Amaç:** Oyundan aldığın her bir iPhone ekran görüntüsünü, App Store'a uygun **Dynamic Island'lı iPhone mockup'ı** ve Batonela'nın **çiçekli, sade, modern ve şık** suluboya kağıt estetiğiyle tek bir mağaza görseline dönüştürmek.

## Nasıl Kullanılır?
1. Gemini'ye **tek seferde 1 adet** iPhone oyun ekran görüntüsü yükle (her ekran görüntüsü için ayrı sohbet/üretim açman en temiz sonucu verir).
2. Aşağıdaki `PROMPT` bloğunu kopyala.
3. İçindeki `[HEADLINE]` ve `[SUBTITLE]` kısımlarını o ekran görüntüsüne uygun Türkçe veya İngilizce başlıkla değiştir (aşağıda hazır örnekler var).
4. Görseli üret; çıktı `9:16` üretilirse bile güvenli kenar boşlukları sayesinde App Store'un **1320 × 2868 px** (6.9") veya **1290 × 2796 px** (6.7") ölçüsüne kırpılmadan tam oturacaktır.

---

## GEMINI PROMPT (Kopyala & Yapıştır)

```text
Create ONE single App Store promotional screenshot image using the attached iPhone gameplay screenshot.

CRITICAL OUTPUT DIMENSIONS & ASPECT RATIO (DO NOT IGNORE):
- Target format: Apple App Store iPhone 6.9" / 6.7" Portrait Screenshot.
- Exact aspect ratio: Tall vertical portrait 9:19.5 (target resolution 1320 x 2868 px or 1290 x 2796 px; if constrained to 9:16, keep extra generous top/bottom safe padding so nothing is ever clipped when fitted to 1320x2868).
- STRICTLY VERTICAL PORTRAIT ONLY. Do NOT generate a square (1:1), 4:5, 3:4 iPad ratio, or landscape image.
- Produce ONLY ONE standalone App Store slide for this single uploaded screenshot (do NOT create a multi-panel collage or grid).

DEVICE MOCKUP SPECIFICATION (iPHONE WITH DYNAMIC ISLAND):
- Place the attached screenshot inside a sleek, modern, photorealistic iPhone 16 Pro / 17 Pro mockup featuring a thin titanium/champagne-silver bezel and the signature pill-shaped **Dynamic Island** cleanly centered at the top of the display.
- CRITICAL SCREEN FIDELITY: Render the uploaded screenshot inside the iPhone screen 100% faithfully, pixel-for-pixel in layout, colors, artwork, and UI text. Do NOT redraw, invent, translate, crop awkwardly, or hallucinate any UI elements inside the phone screen.
- Position the iPhone centered horizontally in the lower ~72% of the canvas (standing upright or with a very subtle, ultra-clean 2–3° editorial perspective tilt), casting a soft, realistic ambient paper shadow underneath.

DESIGN SYSTEM & BOTANICAL AESTHETIC (BATONELA):
- Overall mood: Floral, minimalist, modern, refined, calm, and museum-grade editorial elegance.
- Background: Warm cotton-watercolor paper texture (#F6EFE0 to #FAF4E8) with a gentle warm parchment vignette (#EDE3CE) and ultra-subtle organic paper grain—never sterile pure white, never dark or neon.
- Botanical accents: Tasteful, airy, hand-painted watercolor botanical elements (delicate sage-green leaves #A9B89B / #6F8064, subtle coral-blossom accents #E0605A, fine pressed-flower stems, and thin #D6CCB8 hairline accents) softly framing the outer edges and corners around the phone. Keep the center and behind the typography clean and breathable—never clutter or cover the phone screen or text.

TYPOGRAPHY (TOP HEADER AREA):
- Place a clean, centered editorial text block in the top ~20% of the canvas with generous breathing room above the iPhone:
  - Headline (refined modern editorial serif, deep botanical ink #2E2A27, medium-semibold, crisp legibility): "[HEADLINE]"
  - Subtitle (clean modern sans-serif, soft ink #6B645D, lighter weight, 1–2 short lines): "[SUBTITLE]"
- Do NOT add badges, starbursts, fake App Store stars, price tags, or extra clutter.
```

---

## Hazır Başlık Örnekleri (Ekranına Göre Seç)

| Ekran | Türkçe (`[HEADLINE]` / `[SUBTITLE]`) | English (`[HEADLINE]` / `[SUBTITLE]`) |
| :--- | :--- | :--- |
| **Bulmaca Oynanışı** | `Doğanın Parçalarını Birleştir` / `200 el yapımı suluboya botanik eserini sakinlikle tamamla` | `Piece Together Nature` / `Complete 200 hand-painted botanical watercolors at your own pace` |
| **Tamamlanan Kart (Ön/Arka)** | `Her Eserin Bir Hikayesi Var` / `Tamamladığın her çiçeğin botanik notlarını keşfet` | `Every Bloom Has a Story` / `Flip each finished artwork to read its botanical notes` |
| **Albümler / Dergi Görünümü** | `20 Botanik Koleksiyon` / `Bahar çiçeklerinden nadir orkidelere uzanan huzurlu bir arşiv` | `20 Botanical Albums` / `A peaceful archive from spring petals to rare orchids` |
| **Uygulama Simgesi Seçici** | `Ana Ekranını Kişiselleştir` / `Kilidini açtığın her eseri uygulama simgesi olarak seç` | `Make It Yours` / `Set any unlocked botanical artwork as your Home Screen icon` |
| **Ana Menü / Başlangıç** | `Günün Sessiz Molası` / `Zamanlayıcı yok, baskı yok — yalnızca kağıt, renk ve huzur` | `A Quiet Daily Ritual` / `No timers, no rush — just paper, watercolor, and calm` |
