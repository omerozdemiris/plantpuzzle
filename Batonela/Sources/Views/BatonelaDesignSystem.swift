import SwiftUI
import UIKit

// MARK: - Color Tokens (design.md §2)

enum BatonelaTheme {
    /// #FBF8F1 — Ana arka plan, ekranların zemini
    static let paper = Color(red: 251 / 255, green: 248 / 255, blue: 241 / 255)
    /// #F3EEE4 — İkincil yüzey, bölüm önizleme zemini
    static let paperDeep = Color(red: 243 / 255, green: 238 / 255, blue: 228 / 255)
    /// #FFFEFA — Oyun tuvali (canvas) zemini
    static let ivory = Color(red: 255 / 255, green: 254 / 255, blue: 250 / 255)
    /// #2E2A27 — Birincil metin, başlıklar
    static let ink = Color(red: 46 / 255, green: 42 / 255, blue: 39 / 255)
    /// #6B645D — İkincil metin, etiket açıklamaları
    static let inkSoft = Color(red: 107 / 255, green: 100 / 255, blue: 93 / 255)
    /// #DCD5C9 — İnce çizgiler ve ayırıcılar
    static let hairline = Color(red: 220 / 255, green: 213 / 255, blue: 201 / 255)
    /// #E0605A — Birincil vurgu, ikon çiçeği, ana buton
    static let coral = Color(red: 224 / 255, green: 96 / 255, blue: 90 / 255)
    /// #C44F4A — Butona basılı durum
    static let coralPressed = Color(red: 196 / 255, green: 79 / 255, blue: 74 / 255)
    /// #A9B89B — İkincil vurgu, tamamlanma göstergeleri
    static let sage = Color(red: 169 / 255, green: 184 / 255, blue: 155 / 255)
    /// #6F8064 — Yeşil metin ve ikon detayları
    static let sageDeep = Color(red: 111 / 255, green: 128 / 255, blue: 100 / 255)
    /// Splash edge-matched warm cream (#FAF1E4)
    static let splashCream = Color(red: 249 / 255, green: 240 / 255, blue: 225 / 255)

    static let cornerRadius: CGFloat = 2
}

// MARK: - Typography (design.md §3 — Cormorant Garamond / New York & Inter / SF Pro)

enum BatonelaTypography {
    /// Splash / Büyük başlık: 40pt SemiBold Serif
    static var splashTitle: Font {
        serifFont(name: "CormorantGaramond-SemiBold", size: 40, weight: .semibold, style: .largeTitle)
    }

    /// Ekran başlığı: 28pt SemiBold Serif
    static var screenTitle: Font {
        serifFont(name: "CormorantGaramond-SemiBold", size: 28, weight: .semibold, style: .title)
    }

    /// Bölüm adı (Liste / Etiket): 22pt Italic Serif
    static var levelTitle: Font {
        serifItalicFont(size: 22, style: .title2)
    }

    /// Oynanış üst şerit bölüm adı: 20pt Italic Serif
    static var gameplayTitle: Font {
        serifItalicFont(size: 20, style: .title3)
    }

    /// Kart arka yüz botanik metin: 18pt Serif
    static func botanicalCardText(size: CGFloat = 18) -> Font {
        serifFont(name: "CormorantGaramond-Regular", size: size, weight: .regular, style: .body)
    }

    /// Buton metni: 16pt Medium Sans
    static var button: Font {
        sansFont(name: "Inter-Medium", size: 16, weight: .medium, style: .callout)
    }

    /// Gövde metni: 15pt Regular Sans
    static var body: Font {
        sansFont(name: "Inter-Regular", size: 15, weight: .regular, style: .subheadline)
    }

    /// Etiket (label): 12pt Medium Sans
    static var label: Font {
        sansFont(name: "Inter-Medium", size: 12, weight: .medium, style: .caption)
    }

    private static func serifFont(name: String, size: CGFloat, weight: Font.Weight, style: Font.TextStyle) -> Font {
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size, relativeTo: style)
        }
        return .system(size: size, weight: weight, design: .serif)
    }

    private static func serifItalicFont(size: CGFloat, style: Font.TextStyle) -> Font {
        if UIFont(name: "CormorantGaramond-Italic", size: size) != nil {
            return .custom("CormorantGaramond-Italic", size: size, relativeTo: style)
        }
        return .system(size: size, weight: .regular, design: .serif).italic()
    }

    private static func sansFont(name: String, size: CGFloat, weight: Font.Weight, style: Font.TextStyle) -> Font {
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size, relativeTo: style)
        }
        return .system(size: size, weight: weight, design: .default)
    }
}

// MARK: - Button Styles (design.md §5 — 2pt corners, 120ms visual press, zero haptics)

struct BatonelaPrimaryButtonStyle: ButtonStyle {
    var fullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BatonelaTypography.button)
            .foregroundStyle(BatonelaTheme.paper)
            .frame(maxWidth: fullWidth ? .infinity : 240)
            .frame(height: 52)
            .padding(.horizontal, fullWidth ? 0 : 24)
            .background(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .fill(configuration.isPressed ? BatonelaTheme.coralPressed : BatonelaTheme.coral)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct BatonelaSecondaryButtonStyle: ButtonStyle {
    var height: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BatonelaTypography.button)
            .foregroundStyle(BatonelaTheme.ink)
            .padding(.horizontal, 18)
            .frame(minWidth: 44, minHeight: max(44, height))
            .background(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .fill(configuration.isPressed ? BatonelaTheme.paperDeep : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(BatonelaTheme.ink, lineWidth: 1)
            )
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct BatonelaTextButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BatonelaTypography.body)
            .underline()
            .foregroundStyle(BatonelaTheme.inkSoft.opacity(configuration.isPressed ? 0.65 : 1.0))
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Hairline Divider

struct BatonelaHairline: View {
    var thickness: CGFloat = 1

    var body: some View {
        Rectangle()
            .fill(BatonelaTheme.hairline)
            .frame(height: thickness)
    }
}
