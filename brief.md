# Batonela (PlantPuzzle) — Oyun Tasarım & Teknik Dokümanı (GDD)

- **Uygulama Adı:** Batonela
- **Bundle ID:** `com.omerozdemir.batonela`
- **Hedef Platform:** iOS 17.0+ / iPadOS 17.0+ (Universal, Portrait & Landscape)
- **Repo & Çalışma Kuralı:** Yapılan **her güncelleme ve geliştirme sonrasında** yapılanlar bu dosyaya (`brief.md` Bölüm 10) not alınmalı ve değişiklikler vakit kaybetmeden `https://github.com/omerozdemiris/plantpuzzle.git` (`main`) reposuna commit + push edilmelidir.

## 1. Genel Konsept
**Batonela**, suluboya tablo estetiğinde hazırlanmış birbirinden benzersiz botanik çiçek/bitki illüstrasyonlarını hem görsel hem de metinsel olarak birleştirmeye dayalı, sakin ama tatmin edici bir **iOS / iPadOS (iOS 17+)** puzzle oyunudur.

Oyunda toast bildirimi, "doğru/yanlış" pop-up'ı veya haptic uyarı **yer almaz**. Oyuncu hamlelerinin doğruluğunu yalnızca **gerçek zamanlı yaylı enstrüman akorları (arpej)** ile hisseder. Arka plan müziği yoktur; üst barda yalnızca **Ses Aç/Kapa** kontrolü bulunur.

---

## 2. Görsel Stil ve Varlıklar (Assets)
- **Tarz:** Dokulu suluboya kağıdı üzerinde botanik suluboya tablosu (*Botanical Watercolor Painting*).
- **En-Boy Oranı:** Tüm bölüm görselleri **4:5 dikey oranda** üretilir (ör. `1024x1280` veya `800x1000` piksel).
- **Kompozisyon Kuralı:** Çiçek, yaprak ve suluboya yıkamaları kadrajın her bölgesine dengeli dağılır; böylece parçalara bölündüğünde hiçbir parça tamamen boş kalmaz ve görsel ipucu taşır.
- **Tamamlanma Efekti:** Bölüm tamamlandığında kart bütünleşir, üzerinde zarif bir **parıldama / ışık geçişi (shimmer & sparkle)** efekti oynar ve 3–5 saniyelik final yaylı akor geçişi çalar.

---

## 3. Oynanış ve Kart Mekaniği
### 3.1. Parçalanma Matematiği (Satır + Sütun İlerlemesi)
Bölümler ilerledikçe parça sayısı deterministik bir matris (`rows × cols`) düzeninde artar:
- **Başlangıç (Bölüm 1–3, Alıştırma):** Yalnızca satırlar halinde bölünmüş **3×1 (3 parça)** veya **4×1 (4 parça)** şeritler.
- **Orta Seviye:** **2×2 (4 parça)**, **3×2 (6 parça)**, **3×3 (9 parça)**.
- **İleri Seviye:** **4×3 (12 parça)**, **4×4 (16 parça)**, **5×4 (20 parça)** ve **5×5 (25 parça)**.

### 3.2. Sürükle-Bırak ve Bütünleşme
- Parçalar başlangıçta ekranın tamamına dağılmaz; **canvas içerisinde parçalanmış halde ve sırası karışık** olarak gelir.
- Kullanıcı parçaları **yatay ve dikey düzlemde serbest taşıma (sürükle-bırak)** ile yerleştirip sıralayarak puzzle'ı tamamlamaya çalışır.
- Kullanıcı bir parçayı sürükleyip doğru komşusunun (üst, alt, sol, sağ) yanına getirdiğinde iki parça **mıknatıslanarak birleşir (snap & merge)** ve aradaki kesim çizgisi kaybolur.
- Birleşen parçalar artık **tek bir bütün grup** olarak canvas üzerinde birlikte sürüklenebilir ve diğer uyumlu parçalarla/gruplarla birleştirilebilir.
- Sürükle-bırak ve sıralama mekaniği hem **satır** hem **sütun** komşuluğunu kontrol eder.

### 3.3. Ön Yüz ve Arka Yüz (Çift Taraflı Kart)
- **Ön Yüz (Varsayılan):** Suluboya çiçek tablosunun parçaları.
- **Arka Yüz:** **Yalnızca metinlerden** oluşan (görsel içermeyen) parçalar. Çiçeği anlatan kısa botanik/şiirsel bilgi metni, kartın `rows × cols` düzenine bağlı olarak kelime/cümle bloklarına bölünmüştür. Oyuncu kelimeleri **anlam bütünlüğüne göre** sıralar.
- **Senkron Bağlantı:** Ön yüz ve arka yüz aynı fiziksel kart parçalarının iki yüzüdür. Arka yüzde kelimeleri/cümleleri anlam bütünlüğüne göre doğru sıraya koyan oyuncu, kartı çevirdiğinde ön yüzdeki çiçeği de tamamlamış olur (ve tam tersi).
- **Alıştırma Kuralı:** İlk **3–4 bölümde** kartı çevirme özelliği kilitlidir/gizlidir; oyuncu önce sürükle-bırak ve birleştirme mantığına alışır. 4. veya 5. bölümden itibaren kart çevirme (3D flip animasyonu) aktif olur.

---

## 4. Müzik ve Ses Sistemi Algoritması (`AVAudioUnitSampler`)
- **Motor:** `AVAudioEngine` + `AVAudioUnitSampler` (SoundFont `.sf2` / gerçekçi yaylı enstrüman bankası: keman, viyola, çello ensemble tınısı). Eğer harici `.sf2` yoksa paket içinde yüksek kaliteli sentezlenmiş/örneklenmiş yaylı SoundFont veya çok katmanlı yaylı örnekleri kullanılır.
- **Sıfır Gecikme, Sıfır UI Uyarısı:** Ekranda uyarı/toast/haptic yoktur; tüm geri bildirim kırık akorlar (arpeggio) üzerinden verilir.
- **Akor Haritası:**
  - **Pozitif / Doğru Komşuluk (Hype & Uyum):** İki parça doğru komşu olarak birleştiğinde **Major** veya **Maj7** kırık akor çalınır. Birleşen grup büyüdükçe akor kök notası/dizilimi harmonik olarak yükselir.
  - **Negatif / Yanlış Deneme (Dark & Pesimist):** Parça uyumsuz bir komşunun yanına bırakıldığında veya yanlış kenara yaklaştırıldığında **Minor** veya **Maj7b5 (half-diminished / dark gerilimli)** kırık akor çalınır.
  - **Bölüm Finali:** Tüm parçalar tek bütün haline geldiğinde **3–5 saniyelik** zengin bir yaylı akor geçişi (kadans) çalar.

---

## 5. Bölüm Grupları ve İçerik Yapısı
Her çiçek grubu (koleksiyon) birden fazla bölümden oluşur:
1. **Grup 1: Bahar Çiçekleri (Spring Blossoms)** *(Ücretsiz Başlangıç Paketi)*
   - Bölüm 1: Lale / Tulip (`3×1`)
   - Bölüm 2: Papatya / Daisy (`4×1`)
   - Bölüm 3: Nergis / Daffodil (`2×2`)
   - Bölüm 4: Kiraz Çiçeği / Cherry Blossom (`3×2`) *(Çevirme açılır)*
   - Bölüm 5: Sümbül / Hyacinth (`3×3`)
2. **Grup 2: Kır Çiçekleri (Wildflowers)** *(Kilitli / IAP veya Sıralı İlerleme)*
   - Gelincik, Lavanta, Peygamber Çiçeği, Zambak, Gül (`3×3` → `4×4`)
3. **Grup 3: Tropikal & Egzotik (Tropical Flora)** *(Kilitli / IAP veya Sıralı İlerleme)*
   - Orkide, Cennet Kuşu, Lotus, Hibiskus, Manolya (`4×3` → `5×5`)

*(Not: Her bölümün Türkçe ve İngilizce başlığı ile arka yüz botanik metni bulunur.)*

---

## 6. Çoklu Dil Desteği (Localization)
- **Desteklenen Diller:** Türkçe (`tr`) ve İngilizce (`en`).
- **Kapsam:** Tüm arayüz metinleri (`Localizable.xcstrings`), bölüm adları, çiçek grupları, Game Center metinleri ve **kartların arka yüzündeki botanik yazılar** cihaz diline (veya uygulama içi dil seçimine) göre tam iki dilli çalışır.

---

## 7. Cihaz, Arayüz ve Yönelim (iPhone & iPad)
- **Hedef:** Minimum **iOS 17.0+** (iPhone ve iPad Universal App).
- **Yönelim Desteği:**
  - **Portrait (Dikey):** Üstte minimal başlık/ilerleme/flip butonu, ortada geniş 4:5 uyumlu puzzle canvas'ı.
  - **Landscape (Yatay):** Sol veya üst kenarda ince kontrol şeridi, kalan tüm alanda ferah puzzle çalışma alanı (iPad'de split/geniş canvas optimizasyonu).
- **Teknoloji:** SwiftUI + SpriteKit (`SKView` / `SpriteView` veya akıcı 60/120fps Gesture + CoreAnimation katmanı) + SwiftData / UserDefaults ilerleme kaydı.

---

## 8. Uygulama İçi Satın Alma (StoreKit 2 — IAP)
- Oyuncu bölümleri oynayarak **ücretsiz şekilde sırayla** ilerleyip sonraki grupların kilidini açabilir.
- Sırayla ilerlemek istemeyen kullanıcı, kilitli çiçek gruplarını beklemeden açmak için grup başına **tek seferlik satın alma (Non-Consumable)** yapabilir.
- **Fiyatlandırma (Non-Consumable):**
  - Türkiye (`TRY`): **100 TL** (her kilitli grup/paket için 100 TL).
  - Diğer Ülkeler (`USD` bazlı): **$9.99 (~10$)** (App Store fiyat kademesi üzerinden).
- **StoreKit 2:** Yerel `.storekit` yapılandırma dosyası ile Xcode simülatörde test edilebilir tam entegrasyon + "Satın Alımları Geri Yükle (Restore Purchases)".

---

## 9. Game Center Entegrasyonu
- **Otomatik Karşılama & Kimlik Doğrulama:** `GKLocalPlayer.local.authenticateHandler` ile açılışta nazik karşılama.
- **Liderlik Tabloları (Leaderboards):**
  - Toplam Tamamlanan Çiçek Sayısı
  - En Az Hamleyle Tamamlanan Bölümler
- **Başarımlar (Achievements):**
  - *İlk Filiz (First Sprout):* İlk bölümü tamamla.
  - *Satır Arası (Between the Lines):* İlk kez arka yüzü çevirerek bir bölümü tamamla.
  - *Müzikal Kulak (Harmonic Ear):* Hiç yanlış (minor/maj7b5) hamle yapmadan bir bölümü bitir.
  - *Bahar Koleksiyoneri (Spring Collector):* İlk çiçek grubunu tamamen bitir.
  - *Botanik Ustası (Master Botanist):* Tüm gruplardaki tüm çiçekleri tamamla.

---

## 10. Yapılanlar & İlerleme Notları
- **[2026-11-26]** `brief.md` kapsamlı Oyun Tasarım Dokümanı (GDD) olarak güncellendi; GitHub reposu (`plantpuzzle.git`) bağlandı.
- **[2026-11-26]** Bundle ID (`com.omerozdemir.batonela`), canvas içi karışık başlangıç yerleşimi, arka yüzün yalnızca metinden oluşması, ses ayarları ve ücretsiz sıralı ilerleme + erken kilit açma IAP kuralları netleştirildi.
- **[2026-11-26]** 13 benzersiz 4:5 (`800x1000`) suluboya çiçek tablosu (`Batonela/Resources/Artworks/`) ve `1024x1024` suluboya `AppIcon` üretildi.
- **[2026-11-26]** `BatonelaStrings.sf2` yaylı enstrüman SoundFont'u ve `StringChordEngine` (`AVAudioEngine` + `AVAudioUnitSampler` + Reverb; Major/Maj7 pozitif, Minor/Maj7b5 negatif kırık akorlar ve ~4 sn final kadansı) oluşturuldu.
- **[2026-11-26]** `PuzzleViewModel` (canvas içi karışık grid, serbest 2D sürükle-bırak, grup birleştirme, 3D ön/arka yüz çevirme, ilk 3 bölümde çevirme kilidi, parıldama efekti), `CollectionsView`, `Localizable.xcstrings` (`tr`/`en`), StoreKit 2 (`Batonela.storekit` + `StoreKitManager`) ve Game Center (`GameCenterService`) tamamlandı; `iPhone 17 Pro` ve `iPad Pro 13` simülatörlerinde hatasız derlendi.
- **[2026-11-26]** `Artworks/` klasörü basit çiçeklerden karmaşık bitkilere doğru **20 kategori** (`01_simple_petals` → `20_rare_botanicals`, her kategoride 10 benzersiz bölüm = 200 bölüm hedefi) şeklinde yapılandırıldı; `ArtworkLoader` alt klasörleri indeksleyecek şekilde güncellendi ve `05_culinary_herbs/mint.png` (nane yaprağı) eklendi (toplam 14/200 suluboya görsel hazır; kalanlar görsel üretim kotası `429` sıfırlanmasını bekliyor).
- **[2026-11-26]** `design.md` müze salonu tasarım sistemi uygulandı: `icon.jpeg` tam kapsamlı iOS/iPadOS `AppIcon.appiconset` olarak işlendi; `splash.jpeg` oranı bozulmadan `@1x/@2x/@3x` iPhone çözünürlüğüne (`SplashArtwork` & `SplashFlower`) uyarlandı ve `SplashView` (800ms çiçek belirmesi + 40pt serif başlık + 350ms crossfade) eklendi; tüm kart gölgeleri ve yuvarlak butonlar kaldırılarak `2pt` köşe, `hairline` çizgiler, müze etiketi (`CollectionsView`), sergi salonu oynanış ekranı (`PuzzleGameView`) ve 52pt satırlı `SettingsView` hayata geçirildi.
- **[2026-11-26]** Her güncelleme sonrası `brief.md` kaydı + GitHub push zorunluluğu dokümana eklendi; uygulama ikonu (`AppIcon.appiconset`) doğrudan `splash.jpeg` ortasındaki çiçeğin `1:1` kare kırpılmasıyla (görüntü hiç bozulmadan) yeniden üretildi ve eski `icon.jpeg` silindi.
- **[2026-11-27]** **20 kategori × 10 bölüm = 200 benzersiz bitki/çiçek** kataloğu (`BotanicalCatalog.json`, Türkçe & İngilizce isimler, Latince tür adları, benzersiz arka yüz metinleri ve 19 kilitli kategori için `Batonela.storekit` IAP tanımları) oluşturuldu. Ayrıca 14 yeni `800x1000` (4:5) suluboya tablo üretilip kategorilerine yerleştirildi: `chamomile`, `buttercup`, `anemone` (`01`), `rosemary` (`05`), `lemon` (`06`), `grape` (`07`), `tomato` (`08`), `echeveria` (`11`), `prickly_pear`, `saguaro_bloom` (`12`), `cherry_blossom` (`14`), `passionflower` (`15`), `monstera` (`17`), `protea` (`20`) — toplam **28 / 200** suluboya görsel hazır (sonraki parti görsel üretim kotası `429` sıfırlanmasını bekliyor).
- **[2026-11-27]** Proje hedeflerinden **Mac** ve **Apple Vision** kaldırılarak yalnızca iPhone + iPad (`Portrait` & `Landscape` tam orientation) bırakıldı. **Ana Menü**, **Difficulty** (`Relax`: tüm bölümlerde satır bazlı minimal parça; `Normal`: varsayılan artış; `Difficult`: 1. bölümden itibaren satır+sütun; `Confused`: 1. bölümden itibaren satır+sütun ve `×1.5` parça artışı + değişimde "En Baştan Başla / Kaldığım Yerden Devam Et" onay modalı), **Language** ve güncellenmiş **Settings** (`Haptic Touches`, sonsuz fade-in/fade-out döngülü doğa/kuş sesi `Foreground Sounds` [`foreground.wav`], yaylı akor `Piece Sounds`, 24 saat inaktiflik `Notifications` hatırlatıcısı ve `Unlock All Arts: 250 TL / $15` + tekil albüm `29,99 TL / $1.99`) sayfaları eklendi.
- **[2026-11-27]** **Sıfır Kodla Yeni Bölüm Ekleme Algoritması (Zero-Code Dynamic Asset Discovery)** kuruldu (`FlowerCatalog.swift` & `ArtworkLoader.swift`):
  - Uygulama açılışta `Batonela/Resources/Artworks/$levelnumber_$levelnameslug/$artworkname.png` klasör yapısını çalışma anında otomatik tarar (`Artworks` Xcode'da *Folder Reference* olduğu için yeni klasör/görsel eklendiğinde Xcode'a dosya tanıtmaya veya kod değiştirmeye gerek yoktur; yalnızca sürüm numarasını artırıp Build/Archive almak yeterlidir).
  - Klasörler `$levelnumber` numarasına göre (`01_...`, `02_...`, `21_...`), içindeki görseller ise varsa numara önekine (`01_maple.png`) veya katalog/isim sırasına göre dizilir; henüz içinde görsel bulunmayan boş klasörler arayüzde gösterilmez.
  - Zorluk matrisleri (`Relax`, `Normal`, `Difficult`, `Confused ×1.5`), başlık isimlendirmesi, arka yüz botanik metinleri ve `com.omerozdemir.batonela.section.<levelnumber>` IAP eşleşmeleri yeni eklenen tüm görsellere otomatik uygulanır (istenirse opsiyonel `group.json` / `$artworkname.json` yan dosyalarıyla özel metin de verilebilir).
- **[2026-11-27]** Arayüz tüm ekranlarda daha sıcak krem tonlu dokulu kağıt yüzeyi (`PaperBackgroundView` — `#F6EFE0` / `#FAF4E8` + pamuklu kağıt dokusu ve ince müze çerçevesi) ile zenginleştirildi. Oynanışta sürükle-bırak sırasında parçaların **tuval dışına çıkmaması** ve **bırakıldığında üst üste gelmemesi** (`resolveOverlapIfNeeded`) sağlandı; bölüm tamamlandığında tuvalin ortasında **tamamlanmış bütün suluboya tablo** (`completedArtworkDisplay`) net şekilde gösterilecek biçimde düzeltildi.
- **[2026-11-27]** Oynanış mekaniği **gizli `rows × cols` ızgara + otomatik hizalama (auto-alignment & swap)** mimarisine geçirildi: sürüklenip bırakılan parçalar tuval içindeki gizli ızgara hücrelerine otomatik yanaşarak oturur ve uyumlu komşularla birleşir. `BatonelaStrings.sf2` ve `StringChordEngine` (`AVAudioUnitEQ` 2.1 kHz low-pass + 240 Hz gövde sıcaklığı) doğal oda müziği yaylı grubu tınısına yükseltildi. Zorluk/ayar isimlerindeki İngilizce parantezler kaldırıldı, tipografi ölçeği küçültüldü, `PaperBackgroundView` çerçevesiz saf kağıt dokusuna dönüştürüldü, Ana Menü butonları sanatsal botanik tasarıma (`BatonelaArtisticMenuButtonStyle`) geçirildi ve Koleksiyonlar sayfası yalnızca çerçeveli koleksiyon tuvalleri → iç sayfa (`CollectionDetailView`) yapısına ayrıldı.
- **[2026-11-27]** Doğru eşleşip birleşen parça gruplarının sürükleme ve yer değiştirme sırasında **bir daha asla parçalanmaması** (`applyGridSwap` içinde atomik bütünlük garantisi) sağlandı. Parçalanma eğrisi bölümler ilerledikçe kare/dikdörtgen yerine **yükseklikleri giderek daralan şeritler** (`3×1` → `5×1` → `5×2` → `6×3` → `8×3` → `9×4`; `Confused` modda `10×4`'e kadar) üretecek şekilde güncellendi.
- **[2026-11-27]** Ayarlar ekranındaki etiket **"Sesli geri bildirim"** olarak güncellendi; `StringChordEngine` (`AVAudioUnitSampler` stereo bağlantı sırası, `overallGain: +7.5 dB` ve yüksek nota hızı + `AVAudioSession` aktivasyonu) düzeltilerek yaylı akor seslerinin net duyulması sağlandı.
- **[2026-11-27]** Kök dizine eklenen `Classical_Orchestra.mscz` şablonu ve 367 MB'lık senfonik `.sf2` bankası incelendi; yalnızca **Klasik Yaylı Orkestra** (`String Ens. normal`, `String Ens. slow`, `String Ens. Arco`, `Sect.Violins`, `Sect.Violas`, `Sect.Cellos` — 7 preset, 236 gerçek kayıtlı örnek) içinden ayıklanarak **34.04 MB** boyutunda temiz [BatonelaStrings.sf2](Batonela/Resources/Audio/BatonelaStrings.sf2) oluşturuldu ve oyuna bağlandı.
- **[2026-11-27]** `StringChordEngine` akorları tuşe hassasiyetli yumuşak crescendo (`velocities: 56→94`), kısa basma süresi (`320–380 ms`) ve bölüm bitiminde uzun sekans yerine **tek sıcak çözüm akoru** (`850 ms`) çalacak şekilde rafine edildi. `PuzzleViewModel` içindeki `applyRigidGridPlacement` ile 2+ birleşik grup oluştuğunda grupların birbirinin üzerine/altına serbestçe yer değiştirebilmesi (en yakın geçerli katı yerleşim araması) sağlandı.
- **[2026-11-27]** Ana menü ve diğer ekranlarda kullanılan çiçek logosunun (`SplashFlower.imageset`) krem/beyaz arka planı temizlenerek tam şeffaf PNG'ye dönüştürüldü. `StringChordEngine` akor basış süreleri `+0.5 sn` uzatıldı (`820–1350 ms`) ve ses seviyesi `%30` (`-3.1 dB`) yumuşatıldı.
- **[2026-11-27]** Oynanış ekranındaki dış tuval çerçevesi kaldırıldı, parça ayrım kenarları (`inkSoft` %32, `1.15 pt`) tuval hissiyatını verecek şekilde hafifçe belirginleştirildi ve üst sağa kapalıyken çapraz çizgili minimalist Doğa Sesleri + Sesli Geri Bildirim butonları eklendi; tüm sayfalardaki pamuklu kağıt dokusu (`PaperBackgroundView`) daha pütürlü ve belirgin hale getirildi.
- **[2026-11-27]** Ana Menü **"Oyna"** butonu doğrudan yeni **Sonsuz Döngülü 3D Albüm Karuseli (`CollectionsView`)** ekranına bağlandı; ayrı Koleksiyonlar butonu kaldırılarak menü sadeleştirildi (*Oyna, Zorluk, Dil, Ayarlar*). Karuselde seçilen albüm öne süzülüp modal sanat dergisi olarak açılır ve içindeki bölümler `UIPageViewController(.pageCurl)` tabanlı **gerçekçi kıvrılıp bükülen kağıt animasyonuyla** (`MagazinePageCurlView`) sayfa sayfa gezilip sayfa altındaki **Oyna** butonuyla başlatılır.
- **[2026-11-27]** 3D albüm ekranı iOS 17 yerel `ScrollView` + `.scrollTargetBehavior(.viewAligned)` + `.visualEffect` tabanlı **kararlı dikey 3D kitap rafına** geçirildi (takılma/ters dönme bug'ı tamamen giderildi). Dergi modalında açılıştan 1 sn sonra sağ üst köşede `~1.6 sn` süren **kağıt kıvrım ipucu animasyonu** ve önceki sayfaya dönüş için **soldan sağa sürükleme** desteği eklendi. Ayrıca **ilk açılışta** doğrudan zorluk seçimi → 1. albüm 1. bölüm → Ana Menü akışı (`hasCompletedOnboarding`) kuruldu.
- **[2026-11-27]** Tüm sayfalardaki `PaperBackgroundView` taban kağıt dokusunun üzerine, base krem rengiyle `.multiply` modunda harmanlanan ve **%10 opaklıkta** tek renkli (renksiz/gravür tonlu) **sarmaşık, gül ve yaprak desenleri** (`generateBotanicalVineTile`) eklendi.
- **[2026-11-27]** Tamamlanmış bölümlerde çiçek tablosunun sol üst köşesine yeşil (`sageDeep`) yatay **"Tamamlandı"** kurdelası eklendi; arka plan desenindeki uzun kıvrımlı çizgiler kaldırılarak yalnızca gül ve yaprak motifleri bırakıldı; Ana Menü'deki `Batonela` başlığı altındaki alt açıklama metni kaldırıldı.
- **[2026-11-27]** Başlangıç karıştırması (`generateThoroughlyScrambledIndices`) hiçbir parça kendi yuvasında olmayacak ve `4+` parçalı bölümlerde başlangıçta hiç bitişik eşleşme bulunmayacak şekilde güncellendi. IAP yapısı sadeleştirilerek gelecekte yeni bölümler eklendikçe ek IAP gerektirmeyen tek **Unlock All Arts** (`com.omerozdemir.batonela.unlock_all`, `250 TL` / `$14.99`) ürününe indirildi. Yeni görsel partisinde `crocus` (`02_spring_bulbs`) ve `maidenhair_fern` (`09_forest_ferns`) üretilip eklendi (**30/200** görsel hazır; kalanlar ~1 saat 6 dakika sonra yenilenecek `429` kotasını bekliyor).
- **[2026-11-27]** `MagazinePageCurlView` içindeki hızlı sağa-sola sayfa çevirme crash'i giderildi: `isTransitioning` geçiş kilidi, `UIGestureRecognizerDelegate` ile `UIPageViewController` pan/swipe çakışma önlemi ve sayfa önbellekleme (`cachedPages`) eklendi.
- **[2026-11-27]** İlk açılış 1. bölüm tamamlanma butonundaki metin **"Devam Et"** (`menu_continue`) olarak güncellendi.
- **[2026-11-27]** Eksik kalan **170 / 200** suluboya görseli için kategori bazlı hazır prompt dosyaları ([prompts/](prompts/README.md)) oluşturuldu.
- **[2026-11-27]** İlk 6 albüm (`01_simple_petals` → `06_citrus_grove`, 60/60) kullanıcı tarafından tamamlandı; eklenen yeni görseller `800×1000` (4:5) gerçek PNG formatına standardize edildi, tüm Türkçe/İngilizce arka yüz metinleri denetlenip düzeltildi ve `prompts/` klasörü kalan **125 / 200** görsele göre güncellendi (**75/200** görsel hazır; görsel üretim kotası ~12 dakika sonra yenilenecek).
- **[2026-11-27]** Tüm **20 albüm × 10 bölüm = 200 eserin** Türkçe/İngilizce başlıkları, Latince tür adları ve çift dilli arka yüz botanik metinleri (`BotanicalCatalog.json`) baştan sona denetlenip yazım hatalarından arındırıldı; yalnızca eksik kalan 125 görselin klasörlere eklenmesi kaldı.
- **[2026-11-27]** Ayarlar içerisine **Uygulama Simgesi (`AppIconPickerView`)** seçeneği eklendi: mevcut 75 eser için `Icon_<name>.appiconset` alternatif ikonları üretildi (`ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES`), kilidi açık eserler 4'lü iPhone AppIcon önizleme gridinde listelenir ve seçilen görsel `UIApplication.shared.setAlternateIconName` ile doğrudan ana ekran uygulama ikonu olarak ayarlanır.
- **[2026-11-27]** `AppIconPickerView` içindeki 4:5 görsellerin dikey uzaması düzeltilerek tüm ikon önizlemelerinin cihaz ana ekranındaki gibi tam `1:1` kare kutular halinde görünmesi sağlandı.
- **[2026-11-27]** `07_vineyard_berries` (**10/10 tamamlandı**: `fig`, `strawberry`, `blackberry`, `pomegranate`, `raspberry`, `blueberry`, `olive`, `redcurrant`, `mulberry`) ve `08_kitchen_garden` (`artichoke`, `chili_pepper`, `pumpkin_blossom`, `radish`, `fennel`) olmak üzere **14 yeni suluboya görsel + AppIcon seti** üretilip eklendi (**89 / 200** hazır; kalan 111 görsel için `prompts/` güncellendi, görsel üretim kotası `429` ~4 saat 56 dakika sonra yenilenecek).
- **[2026-11-27]** `08_kitchen_garden` (**10/10 tamamlandı**: eksik `eggplant`, `sweet_pea_pod`, `okra`, `capers` görselleri eklendi, 800×1000 PNG ve 1024×1024 AppIcon setlerine dönüştürüldü); katalog eşleşmesi ve TR/EN metinler doğrulandı (**93 / 200** hazır; kalan 107 görsel için `prompts/` güncellendi).
- **[2026-11-27]** `Batonela.storekit` (`TUR` mağazası için `249.99 TL`) ve `StoreKitManager.displayPrice` StoreKit fiyatı ile senkronize edildi; `ProgressStore.isLevelUnlocked` tüm eserler / albüm satın alındığında albüm içindeki tüm bölümlerin kilidini de açacak şekilde güncellendi.
- **[2026-11-27]** Kök dizine App Store mağaza görselleri için Gemini promptları eklendi: [APPSTORE_IPHONE_PROMPT.md](APPSTORE_IPHONE_PROMPT.md) (9:19.5 Dynamic Island iPhone) ve [APPSTORE_IPAD_PROMPT.md](APPSTORE_IPAD_PROMPT.md) (3:4 iPad Pro 13").
- **[2026-11-27]** App Store mağaza ekran görüntüleri `screenshots/ios/` (`1.jpeg`–`5.jpeg`) ve `screenshots/ipad/` (`1.jpeg`–`3.jpeg`) klasörlerine eklendi; geçici mağaza prompt dosyaları temizlenip repo güncellendi.
- **[2026-11-27]** App Store Connect ölçülerine göre `screenshots/ios/*.jpeg` (`1206×2622` px) ve `screenshots/ipad/*.jpeg` (`2064×2752` px) olarak esnetmesiz biçimde yeniden boyutlandırıldı.
- **[2026-11-27]** Tüm ekran görüntüleri App Store Connect uyumlu `.png` formatına dönüştürüldü (`screenshots/ios/1.png`–`5.png`, `screenshots/ipad/1.png`–`3.png`) ve `5244×2950` px suluboya botanik App Store header görseli ([header.png](screenshots/header.png)) üretilip eklendi.
