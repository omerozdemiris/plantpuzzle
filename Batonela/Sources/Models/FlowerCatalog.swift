import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case en
    case tr

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "EN"
        case .tr: return "TR"
        }
    }

    static var systemDefault: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return code == "tr" ? .tr : .en
    }
}

struct FlowerLevel: Identifiable, Hashable {
    let id: String
    let groupID: String
    let globalIndex: Int
    let artworkName: String
    let rows: Int
    let cols: Int
    let allowsFlip: Bool
    let titleEN: String
    let titleTR: String
    let latinName: String
    let backTextEN: String
    let backTextTR: String

    var totalPieces: Int { rows * cols }

    func title(for language: AppLanguage) -> String {
        language == .tr ? titleTR : titleEN
    }

    func backText(for language: AppLanguage) -> String {
        language == .tr ? backTextTR : backTextEN
    }

    /// Splits the botanical description into `rows * cols` balanced, readable word chunks
    /// so each tile on the back face holds meaningful words to order by comprehension.
    func textChunks(for language: AppLanguage) -> [String] {
        let words = backText(for: language)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        let count = totalPieces
        guard count > 0, !words.isEmpty else {
            return Array(repeating: "", count: max(1, count))
        }

        var chunks: [String] = []
        let base = words.count / count
        let remainder = words.count % count
        var cursor = 0

        for index in 0..<count {
            let take = base + (index < remainder ? 1 : 0)
            if take == 0 {
                chunks.append("•")
            } else {
                let slice = words[cursor..<(cursor + take)]
                chunks.append(slice.joined(separator: " "))
                cursor += take
            }
        }
        return chunks
    }
}

struct FlowerGroup: Identifiable, Hashable {
    let id: String
    let order: Int
    let titleEN: String
    let titleTR: String
    let subtitleEN: String
    let subtitleTR: String
    let iapProductID: String?
    let levels: [FlowerLevel]

    func title(for language: AppLanguage) -> String {
        language == .tr ? titleTR : titleEN
    }

    func subtitle(for language: AppLanguage) -> String {
        language == .tr ? subtitleTR : subtitleEN
    }
}

enum FlowerCatalog {
    static let groups: [FlowerGroup] = [
        FlowerGroup(
            id: "spring",
            order: 0,
            titleEN: "Spring Blossoms",
            titleTR: "Bahar Çiçekleri",
            subtitleEN: "Gentle rows to awaken the garden",
            subtitleTR: "Bahçeyi uyandıran sakin başlangıçlar",
            iapProductID: nil,
            levels: [
                FlowerLevel(
                    id: "tulip",
                    groupID: "spring",
                    globalIndex: 1,
                    artworkName: "tulip",
                    rows: 3,
                    cols: 1,
                    allowsFlip: false,
                    titleEN: "Crimson Tulip",
                    titleTR: "Kızıl Lale",
                    latinName: "Tulipa gesneriana",
                    backTextEN: "The tulip opens its cup toward morning warmth, holding the quiet promise of spring.",
                    backTextTR: "Lale sabahın sıcaklığına doğru kadehini açar, baharın sessiz müjdesini taşır."
                ),
                FlowerLevel(
                    id: "daisy",
                    groupID: "spring",
                    globalIndex: 2,
                    artworkName: "daisy",
                    rows: 4,
                    cols: 1,
                    allowsFlip: false,
                    titleEN: "Oxeye Daisy",
                    titleTR: "Kır Papatyası",
                    latinName: "Leucanthemum vulgare",
                    backTextEN: "White petals circle a golden sun, swaying lightly as meadow winds pass.",
                    backTextTR: "Beyaz taç yapraklar altın bir güneşi sarar, çayır rüzgarıyla usulca salınır."
                ),
                FlowerLevel(
                    id: "daffodil",
                    groupID: "spring",
                    globalIndex: 3,
                    artworkName: "daffodil",
                    rows: 2,
                    cols: 2,
                    allowsFlip: false,
                    titleEN: "Golden Daffodil",
                    titleTR: "Altın Nergis",
                    latinName: "Narcissus pseudonarcissus",
                    backTextEN: "Bright trumpets rise from cool earth, announcing longer days and clear skies.",
                    backTextTR: "Parlak borazanlar serin topraktan yükselir, uzayan günleri ve berrak göğü müjdeler."
                ),
                FlowerLevel(
                    id: "hyacinth",
                    groupID: "spring",
                    globalIndex: 4,
                    artworkName: "hyacinth",
                    rows: 3,
                    cols: 2,
                    allowsFlip: true,
                    titleEN: "Violet Hyacinth",
                    titleTR: "Mor Sümbül",
                    latinName: "Hyacinthus orientalis",
                    backTextEN: "Clustered bells of deep violet release a sweet, lingering perfume at dusk.",
                    backTextTR: "Koyu mor çan kümeleri akşamüstü havaya tatlı ve kalıcı bir koku bırakır."
                )
            ]
        ),
        FlowerGroup(
            id: "wildflowers",
            order: 1,
            titleEN: "Wildflowers",
            titleTR: "Kır Çiçekleri",
            subtitleEN: "Untamed petals across sunlit fields",
            subtitleTR: "Güneşli tarlalarda özgür açan yapraklar",
            iapProductID: "com.omerozdemir.batonela.pack.wildflowers",
            levels: [
                FlowerLevel(
                    id: "poppy",
                    groupID: "wildflowers",
                    globalIndex: 5,
                    artworkName: "poppy",
                    rows: 3,
                    cols: 3,
                    allowsFlip: true,
                    titleEN: "Field Poppy",
                    titleTR: "Gelincik",
                    latinName: "Papaver rhoeas",
                    backTextEN: "Paper-thin scarlet petals tremble in the breeze, glowing like embers among tall grasses.",
                    backTextTR: "Kağıt inceliğindeki kızıl yapraklar rüzgarda titrer, uzun otların arasında kor gibi parlar."
                ),
                FlowerLevel(
                    id: "lavender",
                    groupID: "wildflowers",
                    globalIndex: 6,
                    artworkName: "lavender",
                    rows: 4,
                    cols: 3,
                    allowsFlip: true,
                    titleEN: "Wild Lavender",
                    titleTR: "Yabani Lavanta",
                    latinName: "Lavandula angustifolia",
                    backTextEN: "Slender purple spikes thrive on dry hillsides, carrying calm scent into summer evenings.",
                    backTextTR: "İnce mor başaklar kurak yamaçlarda büyür, yaz akşamlarına dingin bir koku taşır."
                ),
                FlowerLevel(
                    id: "lily",
                    groupID: "wildflowers",
                    globalIndex: 7,
                    artworkName: "lily",
                    rows: 4,
                    cols: 3,
                    allowsFlip: true,
                    titleEN: "Oriental Lily",
                    titleTR: "Zambak",
                    latinName: "Lilium orientale",
                    backTextEN: "Graceful arched petals unfurl with golden stamens, radiating quiet elegance in still garden air.",
                    backTextTR: "Zarif kıvrımlı taç yapraklar altın polenlerle açılır, durgun bahçe havasına asalet katar."
                ),
                FlowerLevel(
                    id: "wild_rose",
                    groupID: "wildflowers",
                    globalIndex: 8,
                    artworkName: "wild_rose",
                    rows: 4,
                    cols: 4,
                    allowsFlip: true,
                    titleEN: "Wild Dog-Rose",
                    titleTR: "Kuşburnu Gülü",
                    latinName: "Rosa canina",
                    backTextEN: "Blush pink blooms crown thorny hedgerows in June, turning into bright autumn rosehips as seasons shift.",
                    backTextTR: "Soluk pembe çiçekler haziranda dikenli çalıları taçlandırır, mevsim dönerken parlak sonbahar meyvelerine dönüşür."
                ),
                FlowerLevel(
                    id: "mint",
                    groupID: "wildflowers",
                    globalIndex: 9,
                    artworkName: "mint",
                    rows: 4,
                    cols: 4,
                    allowsFlip: true,
                    titleEN: "Garden Peppermint",
                    titleTR: "Bahçe Nanesi",
                    latinName: "Mentha piperita",
                    backTextEN: "Crisp serrated leaves carry cool essential oils, awakening quiet garden paths after summer rain.",
                    backTextTR: "Tırtıklı taze yapraklar serin uçucu yağlar taşır, yaz yağmurundan sonra bahçe patikalarını ferahlatır."
                )
            ]
        ),
        FlowerGroup(
            id: "tropical",
            order: 2,
            titleEN: "Tropical Flora",
            titleTR: "Tropikal Flora",
            subtitleEN: "Intricate grids of exotic blooms",
            subtitleTR: "Egzotik çiçeklerin çok parçalı dokusu",
            iapProductID: "com.omerozdemir.batonela.pack.tropical",
            levels: [
                FlowerLevel(
                    id: "orchid",
                    groupID: "tropical",
                    globalIndex: 10,
                    artworkName: "orchid",
                    rows: 4,
                    cols: 3,
                    allowsFlip: true,
                    titleEN: "Moth Orchid",
                    titleTR: "Orkide",
                    latinName: "Phalaenopsis aphrodite",
                    backTextEN: "Balanced along an arching stem, ivory blossoms float like quiet moths resting in filtered forest light.",
                    backTextTR: "Kavisli bir dal boyunca dizilen fildişi çiçekler, süzülen orman ışığında dinlenen kelebekler gibi süzülür."
                ),
                FlowerLevel(
                    id: "bird_of_paradise",
                    groupID: "tropical",
                    globalIndex: 11,
                    artworkName: "bird_of_paradise",
                    rows: 4,
                    cols: 4,
                    allowsFlip: true,
                    titleEN: "Bird of Paradise",
                    titleTR: "Cennet Kuşu",
                    latinName: "Strelitzia reginae",
                    backTextEN: "Fiery orange crests and deep blue tongues emerge from boat-shaped bracts, poised as if ready for flight.",
                    backTextTR: "Ateş turuncusu taçlar ve koyu mavi diller kayık biçimli kınlardan yükselir, uçuşa hazır bir kuşu andırır."
                ),
                FlowerLevel(
                    id: "lotus",
                    groupID: "tropical",
                    globalIndex: 12,
                    artworkName: "lotus",
                    rows: 4,
                    cols: 4,
                    allowsFlip: true,
                    titleEN: "Sacred Lotus",
                    titleTR: "Lotus Çiçeği",
                    latinName: "Nelumbo nucifera",
                    backTextEN: "Rooted beneath tranquil pond mud, the lotus rises unstained above broad emerald leaves to greet dawn.",
                    backTextTR: "Durgun göl çamurunda kök salan lotus, geniş zümrüt yaprakların üzerine lekesiz yükselip şafağı selamlar."
                ),
                FlowerLevel(
                    id: "hibiscus",
                    groupID: "tropical",
                    globalIndex: 13,
                    artworkName: "hibiscus",
                    rows: 5,
                    cols: 4,
                    allowsFlip: true,
                    titleEN: "Tropical Hibiscus",
                    titleTR: "Japon Gülü",
                    latinName: "Hibiscus rosa-sinensis",
                    backTextEN: "Velvet coral petals fan wide around a golden stamen column, capturing the bold warmth of coastal afternoons.",
                    backTextTR: "Kadife mercan yapraklar altın polen sütununun çevresinde genişçe açılır, kıyı öğleden sonralarının sıcaklığını yakalar."
                ),
                FlowerLevel(
                    id: "magnolia",
                    groupID: "tropical",
                    globalIndex: 14,
                    artworkName: "magnolia",
                    rows: 5,
                    cols: 5,
                    allowsFlip: true,
                    titleEN: "Blush Magnolia",
                    titleTR: "Manolya",
                    latinName: "Magnolia soulangeana",
                    backTextEN: "Ancient and sculptural, creamy magnolia cups open along bare winter branches before the first leaves arrive, filling gardens with citrus-sweet grace.",
                    backTextTR: "Kadim ve heykelsi manolya kadehleri, ilk yapraklar gelmeden çıplak dallarda açılır ve bahçeleri turunçgil esintili zarif bir kokuyla doldurur."
                )
            ]
        )
    ]

    static var allLevels: [FlowerLevel] {
        groups.flatMap(\.levels)
    }

    static func level(withID id: String) -> FlowerLevel? {
        allLevels.first { $0.id == id }
    }

    static func nextLevel(after current: FlowerLevel) -> FlowerLevel? {
        let all = allLevels
        guard let idx = all.firstIndex(where: { $0.id == current.id }), idx + 1 < all.count else {
            return nil
        }
        return all[idx + 1]
    }
}
