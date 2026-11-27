# Batonela — App Store iPhone Mağaza Görseli Promptu (Dynamic Island)

> **Amaç:** Oyundan aldığın her bir iPhone ekran görüntüsünü, App Store'a uygun **Dynamic Island'lı iPhone mockup'ı** ve Batonela'nın **çiçekli, sade, modern ve şık** suluboya kağıt estetiğiyle tek bir Türkçe mağaza görseline dönüştürmek.

## Nasıl Kullanılır?
1. Gemini'ye **tek seferde 1 adet** iPhone oyun ekran görüntüsü yükle (her ekran görüntüsü için ayrı sohbet/üretim açman en temiz sonucu verir).
2. Aşağıdaki `PROMPT` bloğunu kopyalayıp yapıştır.
3. İçindeki `[BAŞLIK]` ve `[ALT_BAŞLIK]` kısımlarını o ekran görüntüsüne uygun Türkçe metinle değiştir (örnekler aşağıda; istersen boş bırakıp ekran görüntüsüne göre otomatik Türkçe başlık üretmesini de isteyebilirsin).
4. Görseli üret; çıktı `9:16` üretilirse bile güvenli kenar boşlukları sayesinde App Store'un **1320 × 2868 px** (6.9") veya **1290 × 2796 px** (6.7") ölçüsüne kırpılmadan tam oturacaktır.

---

## GEMINI PROMPT (Kopyala & Yapıştır)

```text
Ekteki iPhone oyun ekran görüntüsünü kullanarak TEK BİR adet Apple App Store tanıtım mağaza görseli oluştur.

KRİTİK ÇIKTI ÖLÇÜLERİ VE EN-BOY ORANI (KESİNLİKLE UYULMALI):
- Hedef format: Apple App Store iPhone 6.9" / 6.7" Dikey Mağaza Ekran Görüntüsü.
- En-boy oranı: Uzun dikey portre 9:19.5 (hedef çözünürlük 1320 x 2868 px veya 1290 x 2796 px; eğer model 9:16 üretmeye zorlanıyorsa, 1320x2868 ölçüsüne uyarlanırken hiçbir yazının veya cihazın kesilmemesi için üstten yeterli güvenli boşluk bırak).
- YALNIZCA DİKEY (PORTRE) ÜRET. Kare (1:1), 4:5, iPad oranı (3:4) veya yatay görsel KESİNLİKLE üretme.
- Bu tek ekran görüntüsü için YALNIZCA 1 ADET bağımsız mağaza görseli üret (çoklu kolaj, yan yana ekranlar veya ızgara yapma).

CİHAZ MOCKUP ÖZELLİKLERİ (DYNAMIC ISLAND'LI iPHONE):
- Ekteki ekran görüntüsünü ince titanyum/şampanya-gümüş çerçeveli, modern ve fotorealistik bir iPhone 16 Pro / 17 Pro mockup'ının içine yerleştir; ekranın üst ortasında **Dynamic Island** hapı net ve temiz biçimde yer alsın.
- EKRAN SADAKATİ: Yüklenen ekran görüntüsünü iPhone ekranının içinde düzeni, renkleri, çizimleri ve arayüz metinleriyle %100 birebir koru. Ekranın içindeki arayüzü yeniden çizme, uydurma, değiştirme veya bozma.
- YAKIN KADRAJ VE ALT KESİM (%75 GÖRÜNÜR): Oyun içi tasarım ve detayların çok net okunması için iPhone mockup'ını büyük ve yakın kadrajla yerleştir. Cihazı tuvalin alt kenarına yasla; iPhone mockup'ının yalnızca **üst %75'lik kısmı** ekranda görünsün, alt ~%25'lik kısmı çerçevenin alt kenarından temizce taşsın. Cihazı yatayda ortala (dik veya çok hafif, şık 2° açıyla) ve kağıt zemine yumuşak, doğal bir gölge düşür.

TASARIM ANLAYIŞI VE HER SAHNEYE ÖZGÜN ARKA PLAN (BATONELA):
- Genel atmosfer: Çiçekli, sade, minimalist, modern, zarif, sakin ve müze kalitesinde editöryal şıklık.
- Zemin: Sıcak pamuk-suluboya kağıt dokusu (#F6EFE0 ile #FAF4E8 arası), kenarlarda hafif sıcak parşömen geçişi (#EDE3CE) ve çok ince doğal kağıt dokusu — asla soğuk bembeyaz, koyu veya neon olmasın.
- HER GÖRSEL İÇİN ÖZGÜN ARKA SAHNE: Bu görsel için, yüklenen ekran görüntüsündeki bitki ve atmosfere uyumlu, **daha önceki görsellerle aynı olmayan tamamen yeni ve özgün bir botanik suluboya arka sahne** tasarla. Zarif suluboya botanik detayları (adaçayı yeşili yapraklar #A9B89B / #6F8064, yumuşak mercan çiçek dokunuşları #E0605A, kurutulmuş kır çiçekleri, narenciye/ot dalları veya ince botanik saplar ile #D6CCB8 ince çizgiler) yalnızca kenar ve köşeleri yumuşakça çerçevelesin. Başlıkların arkası ve cihaz çevresi ferah kalsın; yazıyı veya telefonu asla kapatmasın.

TİPOGRAFİ (ÜST ALAN — YATIK EL YAZISI / KALİGRAFİK SERİF):
- Tuvalin üst ~%20'lik alanında, iPhone'un üzerinde ferah boşluk bırakarak ortalanmış bir başlık ve açıklama bloğu yerleştir (tüm metinler Türkçe karakterlere tam uyumlu ve okunaklı olsun):
  - Başlık: Oyunun kendi arayüzündeki *Cormorant Garamond Italic* fontuna benzeyen zarif, **yatık (italik) el yazısı hisli kaligrafik serif** yazı tipi, koyu botanik mürekkep rengi (#2E2A27), net ve şık: "[BAŞLIK]"
  - Alt Başlık / Açıklama: Aynı zarif **yatık kaligrafik serif** ailesinin daha ince/hafif ağırlığı, yumuşak mürekkep rengi (#6B645D), 1–2 kısa satır: "[ALT_BAŞLIK]"
- Kesinlikle ekstra rozet, yıldız, fiyat etiketi, ok veya gereksiz grafik kalabalığı ekleme.
```

---

## Hazır Türkçe Başlık Örnekleri (Ekranına Göre Seç)

| Ekran | `[BAŞLIK]` | `[ALT_BAŞLIK]` |
| :--- | :--- | :--- |
| **Bulmaca Oynanışı** | `Doğanın Parçalarını Birleştir` | `200 el yapımı suluboya botanik eserini sakinlikle tamamla` |
| **Tamamlanan Kart (Ön/Arka)** | `Her Eserin Bir Hikayesi Var` | `Tamamladığın her çiçeğin botanik notlarını keşfet` |
| **Albümler / Dergi Görünümü** | `20 Botanik Koleksiyon` | `Bahar çiçeklerinden nadir orkidelere uzanan huzurlu bir arşiv` |
| **Uygulama Simgesi Seçici** | `Ana Ekranını Kişiselleştir` | `Kilidini açtığın her eseri uygulama simgesi olarak seç` |
| **Ana Menü / Başlangıç** | `Günün Sessiz Molası` | `Zamanlayıcı yok, baskı yok — yalnızca kağıt, renk ve huzur` |
