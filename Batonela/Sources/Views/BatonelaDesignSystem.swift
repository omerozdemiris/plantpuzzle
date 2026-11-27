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

// MARK: - Frameless Watercolor Paper Surface

/// Renders a frameless, tactile cotton-watercolor paper background with organic grain and soft warmth.
struct PaperBackgroundView: View {
    var baseColor: Color = BatonelaTheme.paper

    private static let grainImage: UIImage = generatePaperGrainTile()
    private static let botanicalPatternImage: UIImage = generateBotanicalVineTile()

    var body: some View {
        ZStack {
            baseColor

            RadialGradient(
                colors: [
                    Color.white.opacity(0.18),
                    Color.clear,
                    BatonelaTheme.paperDeep.opacity(0.42)
                ],
                center: .center,
                startRadius: 60,
                endRadius: 680
            )

            Image(uiImage: Self.grainImage)
                .resizable(resizingMode: .tile)
                .opacity(0.48)
                .blendMode(.multiply)

            // Monochrome botanical vine, rose & leaf engraving blended at 10% opacity
            Image(uiImage: Self.botanicalPatternImage)
                .resizable(resizingMode: .tile)
                .opacity(0.10)
                .blendMode(.multiply)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private static func generateBotanicalVineTile() -> UIImage {
        let size: CGFloat = 280
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor(red: 107 / 255, green: 100 / 255, blue: 93 / 255, alpha: 1.0).cgColor)
            cg.setFillColor(UIColor(red: 107 / 255, green: 100 / 255, blue: 93 / 255, alpha: 0.14).cgColor)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            // Draw across 3x3 wrap offsets so stems, roses & leaves tile seamlessly
            let offsets: [CGFloat] = [-size, 0, size]
            for ox in offsets {
                for oy in offsets {
                    cg.saveGState()
                    cg.translateBy(x: ox, y: oy)

                    // 1. Flowing S-curve climbing vine stem
                    cg.setLineWidth(1.25)
                    let vine = UIBezierPath()
                    vine.move(to: CGPoint(x: 40, y: 0))
                    vine.addCurve(
                        to: CGPoint(x: 210, y: 140),
                        controlPoint1: CGPoint(x: 110, y: 55),
                        controlPoint2: CGPoint(x: 230, y: 75)
                    )
                    vine.addCurve(
                        to: CGPoint(x: 40, y: 280),
                        controlPoint1: CGPoint(x: 190, y: 205),
                        controlPoint2: CGPoint(x: 15, y: 225)
                    )
                    cg.addPath(vine.cgPath)
                    cg.strokePath()

                    // Secondary delicate vine branch
                    cg.setLineWidth(0.95)
                    let branch = UIBezierPath()
                    branch.move(to: CGPoint(x: 162, y: 84))
                    branch.addQuadCurve(to: CGPoint(x: 258, y: 42), controlPoint: CGPoint(x: 208, y: 48))
                    branch.move(to: CGPoint(x: 146, y: 192))
                    branch.addQuadCurve(to: CGPoint(x: 244, y: 236), controlPoint: CGPoint(x: 195, y: 226))
                    cg.addPath(branch.cgPath)
                    cg.strokePath()

                    // 2. Botanical roses at balanced nodes
                    drawRose(in: cg, center: CGPoint(x: 82, y: 44), radius: 22)
                    drawRose(in: cg, center: CGPoint(x: 210, y: 140), radius: 26)
                    drawRose(in: cg, center: CGPoint(x: 108, y: 224), radius: 19)

                    // 3. Pointed botanical leaves & curling tendrils
                    drawLeaf(in: cg, base: CGPoint(x: 118, y: 60), angle: -0.65, length: 34)
                    drawLeaf(in: cg, base: CGPoint(x: 175, y: 102), angle: 0.45, length: 30)
                    drawLeaf(in: cg, base: CGPoint(x: 228, y: 168), angle: 0.72, length: 32)
                    drawLeaf(in: cg, base: CGPoint(x: 158, y: 204), angle: -2.25, length: 28)
                    drawLeaf(in: cg, base: CGPoint(x: 244, y: 236), angle: 0.35, length: 26)
                    drawLeaf(in: cg, base: CGPoint(x: 48, y: 156), angle: -1.15, length: 30)

                    drawTendril(in: cg, start: CGPoint(x: 256, y: 42), scale: 1.0)
                    drawTendril(in: cg, start: CGPoint(x: 68, y: 196), scale: -0.9)

                    cg.restoreGState()
                }
            }
        }
    }

    private static func drawRose(in cg: CGContext, center: CGPoint, radius: CGFloat) {
        cg.saveGState()
        cg.translateBy(x: center.x, y: center.y)

        // Outer scalloped rose petals (5 petals)
        cg.setLineWidth(1.0)
        for i in 0..<5 {
            let a = CGFloat(i) * (2.0 * .pi / 5.0) - .pi / 2
            let p1 = CGPoint(x: cos(a - 0.52) * radius * 0.55, y: sin(a - 0.52) * radius * 0.55)
            let tip = CGPoint(x: cos(a) * radius, y: sin(a) * radius)
            let p2 = CGPoint(x: cos(a + 0.52) * radius * 0.55, y: sin(a + 0.52) * radius * 0.55)
            let petal = UIBezierPath()
            petal.move(to: p1)
            petal.addQuadCurve(to: tip, controlPoint: CGPoint(x: cos(a - 0.35) * radius * 1.05, y: sin(a - 0.35) * radius * 1.05))
            petal.addQuadCurve(to: p2, controlPoint: CGPoint(x: cos(a + 0.35) * radius * 1.05, y: sin(a + 0.35) * radius * 1.05))
            cg.addPath(petal.cgPath)
            cg.drawPath(using: .fillStroke)
        }

        // Inner rose spiral
        cg.setLineWidth(0.85)
        let spiral = UIBezierPath()
        for step in 0...32 {
            let t = CGFloat(step) / 32.0
            let ang = t * 3.4 * .pi
            let r = t * radius * 0.48
            let pt = CGPoint(x: cos(ang) * r, y: sin(ang) * r)
            if step == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
        }
        cg.addPath(spiral.cgPath)
        cg.strokePath()
        cg.restoreGState()
    }

    private static func drawLeaf(in cg: CGContext, base: CGPoint, angle: CGFloat, length: CGFloat) {
        cg.saveGState()
        cg.translateBy(x: base.x, y: base.y)
        cg.rotate(by: angle)

        let width = length * 0.40
        let leaf = UIBezierPath()
        leaf.move(to: .zero)
        leaf.addQuadCurve(to: CGPoint(x: length, y: 0), controlPoint: CGPoint(x: length * 0.45, y: -width))
        leaf.addQuadCurve(to: .zero, controlPoint: CGPoint(x: length * 0.45, y: width))
        cg.setLineWidth(0.95)
        cg.addPath(leaf.cgPath)
        cg.drawPath(using: .fillStroke)

        // Central vein + subtle side veins
        cg.setLineWidth(0.65)
        cg.move(to: .zero)
        cg.addLine(to: CGPoint(x: length * 0.88, y: 0))
        cg.move(to: CGPoint(x: length * 0.35, y: 0))
        cg.addLine(to: CGPoint(x: length * 0.55, y: -width * 0.38))
        cg.move(to: CGPoint(x: length * 0.45, y: 0))
        cg.addLine(to: CGPoint(x: length * 0.65, y: width * 0.36))
        cg.strokePath()
        cg.restoreGState()
    }

    private static func drawTendril(in cg: CGContext, start: CGPoint, scale: CGFloat) {
        cg.saveGState()
        cg.translateBy(x: start.x, y: start.y)
        cg.setLineWidth(0.75)
        let curl = UIBezierPath()
        curl.move(to: .zero)
        curl.addCurve(
            to: CGPoint(x: 16 * scale, y: -12),
            controlPoint1: CGPoint(x: 12 * scale, y: -4),
            controlPoint2: CGPoint(x: 22 * scale, y: -18)
        )
        curl.addCurve(
            to: CGPoint(x: 10 * scale, y: -6),
            controlPoint1: CGPoint(x: 11 * scale, y: -6),
            controlPoint2: CGPoint(x: 8 * scale, y: -10)
        )
        cg.addPath(curl.cgPath)
        cg.strokePath()
        cg.restoreGState()
    }

    private static func generatePaperGrainTile() -> UIImage {
        let size = 192
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        var pixels = [UInt8](repeating: 255, count: size * size * 4)

        var state: UInt32 = 0x5A17B321
        for y in 0..<size {
            for x in 0..<size {
                state = state &* 1664525 &+ 1013904223
                let fine = Int((state >> 24) & 0xFF)
                let micro = Int((state >> 16) & 0xFF)
                let wave = Int(5.5 * sin(Double(x) * 0.24) * cos(Double(y) * 0.22))
                let fiber = ((micro % 19 == 0) ? -7 : 0)
                let raw = 232 + (fine % 22) + wave + fiber
                let val = UInt8(min(255, max(214, raw)))
                let idx = (y * size + x) * 4
                pixels[idx] = val
                pixels[idx + 1] = UInt8(max(0, Int(val) - 3))
                pixels[idx + 2] = UInt8(max(0, Int(val) - 10))
                pixels[idx + 3] = 255
            }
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

// MARK: - Refined Typography (Compact & Balanced)

enum BatonelaTypography {
    static var splashTitle: Font {
        serifFont(name: "CormorantGaramond-SemiBold", size: 34, weight: .semibold, style: .largeTitle)
    }

    static var screenTitle: Font {
        serifFont(name: "CormorantGaramond-SemiBold", size: 23, weight: .semibold, style: .title2)
    }

    static var levelTitle: Font {
        serifItalicFont(size: 18, style: .title3)
    }

    static var gameplayTitle: Font {
        serifItalicFont(size: 17, style: .headline)
    }

    static func botanicalCardText(size: CGFloat = 15) -> Font {
        serifFont(name: "CormorantGaramond-Regular", size: size, weight: .regular, style: .body)
    }

    static var button: Font {
        sansFont(name: "Inter-Medium", size: 14, weight: .medium, style: .callout)
    }

    static var body: Font {
        sansFont(name: "Inter-Regular", size: 13.5, weight: .regular, style: .subheadline)
    }

    static var label: Font {
        sansFont(name: "Inter-Medium", size: 10.5, weight: .medium, style: .caption2)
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
            .frame(maxWidth: fullWidth ? .infinity : 230)
            .frame(height: 46)
            .padding(.horizontal, fullWidth ? 0 : 20)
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
            .padding(.horizontal, 16)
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

/// Artistic botanical folio button for the Main Menu.
struct BatonelaArtisticMenuButtonStyle: ButtonStyle {
    var isPrimary: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            // Subtle botanical accent bar
            Rectangle()
                .fill(isPrimary ? BatonelaTheme.paper.opacity(0.85) : BatonelaTheme.sage)
                .frame(width: 2.5, height: 18)

            configuration.label
                .font(isPrimary ? BatonelaTypography.levelTitle : BatonelaTypography.button)
                .foregroundStyle(isPrimary ? BatonelaTheme.paper : BatonelaTheme.ink)

            Spacer(minLength: 6)

            Image(systemName: isPrimary ? "leaf.fill" : "chevron.right")
                .font(.system(size: isPrimary ? 12 : 10, weight: .regular))
                .foregroundStyle(isPrimary ? BatonelaTheme.paper.opacity(0.85) : BatonelaTheme.inkSoft)
        }
        .padding(.horizontal, 18)
        .frame(height: isPrimary ? 50 : 45)
        .background(
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .fill(
                    isPrimary
                        ? (configuration.isPressed ? BatonelaTheme.coralPressed : BatonelaTheme.coral)
                        : (configuration.isPressed ? BatonelaTheme.paperDeep : BatonelaTheme.ivory.opacity(0.75))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .strokeBorder(
                    isPrimary ? Color.clear : BatonelaTheme.hairline,
                    lineWidth: 0.85
                )
        )
        .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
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
