import SwiftUI
import UIKit

// MARK: - Color Tokens (Warm Cream Paper Palette)

enum BatonelaTheme {
    /// #F6EFE0 — Sıcak krem kağıt ana arka plan
    static let paper = Color(red: 246 / 255, green: 239 / 255, blue: 224 / 255)
    /// #EDE3CE — İkincil parşömen yüzeyi
    static let paperDeep = Color(red: 237 / 255, green: 227 / 255, blue: 206 / 255)
    /// #FAF4E8 — Oyun tuvali (canvas) sıcak krem zemini
    static let ivory = Color(red: 250 / 255, green: 244 / 255, blue: 232 / 255)
    /// #2E2A27 — Birincil metin, başlıklar
    static let ink = Color(red: 46 / 255, green: 42 / 255, blue: 39 / 255)
    /// #6B645D — İkincil metin, etiket açıklamaları
    static let inkSoft = Color(red: 107 / 255, green: 100 / 255, blue: 93 / 255)
    /// #D6CCB8 — İnce çizgiler ve ayırıcılar
    static let hairline = Color(red: 214 / 255, green: 204 / 255, blue: 184 / 255)
    /// #E0605A — Birincil vurgu, ikon çiçeği, ana buton
    static let coral = Color(red: 224 / 255, green: 96 / 255, blue: 90 / 255)
    /// #C44F4A — Butona basılı durum
    static let coralPressed = Color(red: 196 / 255, green: 79 / 255, blue: 74 / 255)
    /// #A9B89B — İkincil vurgu, tamamlanma göstergeleri
    static let sage = Color(red: 169 / 255, green: 184 / 255, blue: 155 / 255)
    /// #6F8064 — Yeşil metin ve ikon detayları
    static let sageDeep = Color(red: 111 / 255, green: 128 / 255, blue: 100 / 255)
    /// Splash edge-matched warm cream
    static let splashCream = Color(red: 249 / 255, green: 240 / 255, blue: 225 / 255)

    static let cornerRadius: CGFloat = 2
}

// MARK: - Procedural Watercolor Paper Surface

/// Renders a tactile, warm cream watercolor paper background with subtle organic grain
/// and soft archival edge warmth, keeping performance at 120fps.
struct PaperBackgroundView: View {
    var baseColor: Color = BatonelaTheme.paper
    var showArchivalFrame: Bool = false

    private static let grainImage: UIImage = generatePaperGrainTile()

    var body: some View {
        ZStack {
            baseColor

            RadialGradient(
                colors: [
                    Color.white.opacity(0.22),
                    Color.clear,
                    BatonelaTheme.paperDeep.opacity(0.45)
                ],
                center: .center,
                startRadius: 80,
                endRadius: 650
            )

            Image(uiImage: Self.grainImage)
                .resizable(resizingMode: .tile)
                .opacity(0.24)
                .blendMode(.multiply)

            if showArchivalFrame {
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(BatonelaTheme.hairline.opacity(0.7), lineWidth: 0.75)
                    .padding(10)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private static func generatePaperGrainTile() -> UIImage {
        let size = 160
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        var pixels = [UInt8](repeating: 255, count: size * size * 4)

        // Deterministic subtle warm paper fiber speckles
        var state: UInt32 = 0x5A17B321
        for i in 0..<(size * size) {
            state = state &* 1664525 &+ 1013904223
            let noise = Int((state >> 24) & 0xFF)
            // Softly modulate around 244..255 for delicate cotton-paper grain
            let val = UInt8(243 + (noise % 13))
            let idx = i * 4
            pixels[idx] = val
            pixels[idx + 1] = UInt8(max(0, Int(val) - 2))
            pixels[idx + 2] = UInt8(max(0, Int(val) - 6))
            pixels[idx + 3] = 255
        }

        let ctx = CGContext(
            data: &pixels,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        return UIImage(cgImage: ctx.makeImage()!)
    }
}

// MARK: - Typography (Cormorant Garamond / New York & Inter / SF Pro)

enum BatonelaTypography {
    static var splashTitle: Font {
        serifFont(name: "CormorantGaramond-SemiBold", size: 40, weight: .semibold, style: .largeTitle)
    }

    static var screenTitle: Font {
        serifFont(name: "CormorantGaramond-SemiBold", size: 28, weight: .semibold, style: .title)
    }

    static var levelTitle: Font {
        serifItalicFont(size: 22, style: .title2)
    }

    static var gameplayTitle: Font {
        serifItalicFont(size: 20, style: .title3)
    }

    static func botanicalCardText(size: CGFloat = 18) -> Font {
        serifFont(name: "CormorantGaramond-Regular", size: size, weight: .regular, style: .body)
    }

    static var button: Font {
        sansFont(name: "Inter-Medium", size: 16, weight: .medium, style: .callout)
    }

    static var body: Font {
        sansFont(name: "Inter-Regular", size: 15, weight: .regular, style: .subheadline)
    }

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

// MARK: - Button Styles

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
                    .fill(configuration.isPressed ? BatonelaTheme.paperDeep : BatonelaTheme.ivory.opacity(0.65))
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
