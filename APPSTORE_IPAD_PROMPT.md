# Batonela — App Store iPad Mağaza Görseli Promptu (iPad Pro 13")

> **Amaç:** Oyundan aldığın her bir iPad ekran görüntüsünü, App Store'un **iPad 13" / 12.9"** ölçülerine uygun modern çerçeveli iPad mockup'ı ve Batonela'nın **çiçekli, sade, modern ve şık** suluboya kağıt estetiğiyle tek bir mağaza görseline dönüştürmek.

## Nasıl Kullanılır?
1. Gemini'ye **tek seferde 1 adet** iPad oyun ekran görüntüsü yükle (her ekran görüntüsü için ayrı üretim yap).
2. Aşağıdaki `PROMPT` bloğunu kopyala.
3. `[HEADLINE]` ve `[SUBTITLE]` kısımlarını o ekran görüntüsüne uygun Türkçe veya İngilizce başlıkla değiştir (örnekler aşağıda).
4. **Önemli:** Bu prompt özellikle **3:4 dikey iPad App Store oranına (`2064 × 2752 px` / `2048 × 2732 px`)** göre yazılmıştır; iPhone gibi uzun `9:16` oranında veya Dynamic Island ile üretmemesi için açık uyarılar içerir.

---

## GEMINI PROMPT (Kopyala & Yapıştır)

```text
Create ONE single App Store promotional screenshot image using the attached iPad gameplay screenshot.

CRITICAL OUTPUT DIMENSIONS & ASPECT RATIO (DO NOT IGNORE):
- Target format: Apple App Store iPad 13" / 12.9" Portrait Screenshot.
- Exact aspect ratio: **3:4 Portrait** (target resolution **2064 x 2752 px** or **2048 x 2732 px**).
- STRICTLY 3:4 PORTRAIT FOR iPAD ONLY. Do NOT use tall narrow iPhone proportions (9:16 or 9:19.5), do NOT generate a square (1:1), and do NOT generate landscape unless the uploaded screenshot is landscape.
- Produce ONLY ONE standalone App Store slide for this single uploaded screenshot (do NOT create a multi-panel collage or grid).

DEVICE MOCKUP SPECIFICATION (MODERN iPAD PRO — NO DYNAMIC ISLAND):
- Place the attached screenshot inside a sleek, modern, photorealistic **iPad Pro 13-inch** mockup with ultra-thin uniform aluminum/silver bezels and softly rounded display corners.
- STRICT HARDWARE WARNING: An iPad does NOT have a Dynamic Island or a notch! Keep the iPad bezel completely clean and uniform on all four sides. Never draw an iPhone body or Dynamic Island.
- CRITICAL SCREEN FIDELITY: Render the uploaded screenshot inside the iPad display 100% faithfully, preserving its exact 3:4 tablet layout, proportions, artwork, colors, and UI text. Do NOT redraw, stretch into an iPhone aspect ratio, invent, or hallucinate any UI elements inside the screen.
- Position the iPad centered horizontally in the lower ~75% of the canvas (standing cleanly upright with generous horizontal breathing room on the wider 3:4 canvas), casting a soft, realistic ambient shadow onto the paper surface beneath.

DESIGN SYSTEM & BOTANICAL AESTHETIC (BATONELA):
- Overall mood: Floral, minimalist, modern, refined, calm, and museum-grade editorial elegance.
- Background: Warm cotton-watercolor paper texture (#F6EFE0 to #FAF4E8) with a gentle warm parchment vignette (#EDE3CE) and ultra-subtle organic paper grain—never sterile pure white, never dark or neon.
- Botanical accents: Tasteful, airy, hand-painted watercolor botanical elements (delicate sage-green leaves #A9B89B / #6F8064, subtle coral-blossom accents #E0605A, fine pressed-flower stems, and thin #D6CCB8 hairline rules) softly framing the outer corners and margins around the iPad. Keep the background behind the text and around the device airy and uncluttered—never overlap the iPad screen or headline.

TYPOGRAPHY (TOP HEADER AREA):
- Place a clean, centered editorial text block in the top ~18–20% of the 3:4 canvas with generous margins:
  - Headline (refined modern editorial serif, deep botanical ink #2E2A27, medium-semibold, crisp legibility): "[HEADLINE]"
  - Subtitle (clean modern sans-serif, soft ink #6B645D, lighter weight, 1 short line): "[SUBTITLE]"
- Do NOT add badges, starbursts, fake App Store stars, price tags, or extra clutter.
```

---

## Hazır Başlık Örnekleri (Ekranına Göre Seç)

| Ekran | Türkçe (`[HEADLINE]` / `[SUBTITLE]`) | English (`[HEADLINE]` / `[SUBTITLE]`) |
| :--- | :--- | :--- |
| **Bulmaca Oynanışı** | `Doğanın Parçalarını Birleştir` / `200 el yapımı suluboya botanik eserini geniş tuvalde tamamla` | `Piece Together Nature` / `Complete 200 hand-painted botanical watercolors on a wide canvas` |
| **Tamamlanan Kart (Ön/Arka)** | `Her Eserin Bir Hikayesi Var` / `Tamamladığın her çiçeğin botanik notlarını keşfet` | `Every Bloom Has a Story` / `Flip each finished artwork to read its botanical notes` |
| **Albümler / Dergi Görünümü** | `20 Botanik Koleksiyon` / `Bahar çiçeklerinden nadir orkidelere uzanan huzurlu bir arşiv` | `20 Botanical Albums` / `A peaceful archive from spring petals to rare orchids` |
| **Ana Menü / Başlangıç** | `Günün Sessiz Molası` / `Zamanlayıcı yok, baskı yok — yalnızca kağıt, renk ve huzur` | `A Quiet Daily Ritual` / `No timers, no rush — just paper, watercolor, and calm` |
